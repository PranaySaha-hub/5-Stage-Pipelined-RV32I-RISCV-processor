#!/usr/bin/env python3
"""
Random test generator for the RV32I single-cycle core.

For each test it:
  1. builds a random program (ALU ops, shifts, compares, lui/auipc,
     byte/half/word loads and stores, branches, jal, jalr),
  2. runs it on a small Python model of RV32I (the reference),
  3. writes <name>.hex, <name>.reg and <name>.mem for tb_self.sv.

The expected values come from this model, not from the Verilog design,
so a bug in the design shows up as a FAIL.

Usage: python3 gen_random.py [count] [first_seed] [out_dir]
"""
import random, sys, os

M32 = 0xFFFFFFFF
def s32(x): x &= M32; return x - (1 << 32) if x & 0x80000000 else x
def sext(v, bits): v &= (1 << bits) - 1; return v - (1 << bits) if v >> (bits - 1) else v

# ---------------- encoders ----------------
def R(f7, rs2, rs1, f3, rd):  return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | 0x33
def I(imm, rs1, f3, rd, op):  return ((imm & 0xFFF) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op
def S(imm, rs2, rs1, f3):
    imm &= 0xFFF
    return ((imm >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((imm & 31) << 7) | 0x23
def B(imm, rs2, rs1, f3):
    imm &= 0x1FFF
    return (((imm >> 12) & 1) << 31) | (((imm >> 5) & 0x3F) << 25) | (rs2 << 20) | (rs1 << 15) | \
           (f3 << 12) | (((imm >> 1) & 0xF) << 8) | (((imm >> 11) & 1) << 7) | 0x63
def U(imm20, rd, op): return ((imm20 & 0xFFFFF) << 12) | (rd << 7) | op
def J(imm, rd):
    imm &= 0x1FFFFF
    return (((imm >> 20) & 1) << 31) | (((imm >> 1) & 0x3FF) << 21) | (((imm >> 11) & 1) << 20) | \
           (((imm >> 12) & 0xFF) << 12) | (rd << 7) | 0x6F

R_OPS = {'add': (0, 0), 'sub': (0x20, 0), 'sll': (0, 1), 'slt': (0, 2), 'sltu': (0, 3),
         'xor': (0, 4), 'srl': (0, 5), 'sra': (0x20, 5), 'or': (0, 6), 'and': (0, 7)}
I_OPS = {'addi': 0, 'slti': 2, 'sltiu': 3, 'xori': 4, 'ori': 6, 'andi': 7}
SH_OPS = {'slli': (0, 1), 'srli': (0, 5), 'srai': (0x20, 5)}
LD = {'lb': 0, 'lh': 1, 'lw': 2, 'lbu': 4, 'lhu': 5}
ST = {'sb': 0, 'sh': 1, 'sw': 2}
BR = {'beq': 0, 'bne': 1, 'blt': 4, 'bge': 5, 'bltu': 6, 'bgeu': 7}
SIZE = {'lb': 1, 'lbu': 1, 'sb': 1, 'lh': 2, 'lhu': 2, 'sh': 2, 'lw': 4, 'sw': 4}

BASE_REG, BASE_ADDR = 31, 0x200      # x31 always points into data memory (1 KB)
MEM_BYTES = 1024
END = 0x0000006F                      # jal x0, 0  = end marker

def encode(ins):
    k = ins[0]
    if k in R_OPS:  f7, f3 = R_OPS[k]; _, rd, rs1, rs2 = ins; return R(f7, rs2, rs1, f3, rd)
    if k in I_OPS:  _, rd, rs1, imm = ins; return I(imm, rs1, I_OPS[k], rd, 0x13)
    if k in SH_OPS: f7, f3 = SH_OPS[k]; _, rd, rs1, sh = ins; return I((f7 << 5) | sh, rs1, f3, rd, 0x13)
    if k == 'lui':   _, rd, imm20 = ins; return U(imm20, rd, 0x37)
    if k == 'auipc': _, rd, imm20 = ins; return U(imm20, rd, 0x17)
    if k in LD:     _, rd, rs1, imm = ins; return I(imm, rs1, LD[k], rd, 0x03)
    if k in ST:     _, rs2, rs1, imm = ins; return S(imm, rs2, rs1, ST[k])
    if k in BR:     _, rs1, rs2, off = ins; return B(off, rs2, rs1, BR[k])
    if k == 'jal':   _, rd, off = ins; return J(off, rd)
    if k == 'jalr':  _, rd, rs1, imm = ins; return I(imm, rs1, 0, rd, 0x67)
    if k == 'end':   return END
    raise ValueError(k)

# ---------------- reference model ----------------
def run(prog):
    x = [0] * 32
    mem = bytearray(MEM_BYTES)
    pc = 0
    for _ in range(10000):
        ins = prog[pc // 4]; k = ins[0]; nxt = pc + 4
        def wr(rd, v):
            if rd: x[rd] = v & M32
        if k == 'end':
            return x, mem
        if k in R_OPS:
            _, rd, a, b = ins; A, Bv = x[a], x[b]; sh = Bv & 31
            v = {'add': A + Bv, 'sub': A - Bv, 'sll': A << sh, 'slt': int(s32(A) < s32(Bv)),
                 'sltu': int(A < Bv), 'xor': A ^ Bv, 'srl': A >> sh, 'sra': s32(A) >> sh,
                 'or': A | Bv, 'and': A & Bv}[k]
            wr(rd, v)
        elif k in I_OPS:
            _, rd, a, imm = ins; A = x[a]; im = imm & M32
            v = {'addi': A + imm, 'slti': int(s32(A) < imm), 'sltiu': int(A < im),
                 'xori': A ^ im, 'ori': A | im, 'andi': A & im}[k]
            wr(rd, v)
        elif k in SH_OPS:
            _, rd, a, sh = ins; A = x[a]
            wr(rd, {'slli': A << sh, 'srli': A >> sh, 'srai': s32(A) >> sh}[k])
        elif k == 'lui':   wr(ins[1], ins[2] << 12)
        elif k == 'auipc': wr(ins[1], pc + (ins[2] << 12))
        elif k in LD:
            _, rd, a, imm = ins; ad = (x[a] + imm) & M32; n = SIZE[k]
            v = int.from_bytes(mem[ad:ad + n], 'little')
            if k in ('lb', 'lh'): v = sext(v, 8 * n)
            wr(rd, v)
        elif k in ST:
            _, b, a, imm = ins; ad = (x[a] + imm) & M32; n = SIZE[k]
            mem[ad:ad + n] = (x[b] & ((1 << (8 * n)) - 1)).to_bytes(n, 'little')
        elif k in BR:
            _, a, b, off = ins; A, Bv = x[a], x[b]
            t = {'beq': A == Bv, 'bne': A != Bv, 'blt': s32(A) < s32(Bv), 'bge': s32(A) >= s32(Bv),
                 'bltu': A < Bv, 'bgeu': A >= Bv}[k]
            if t: nxt = pc + off
        elif k == 'jal':
            _, rd, off = ins; wr(rd, pc + 4); nxt = pc + off
        elif k == 'jalr':
            _, rd, a, imm = ins; tgt = (x[a] + imm) & M32 & ~1; wr(rd, pc + 4); nxt = tgt
        pc = nxt
    raise RuntimeError("program did not end")

# ---------------- random program builder ----------------
def gen(seed, length=120):
    r = random.Random(seed)
    data_regs = list(range(1, 31))                 # x31 is reserved as the memory base
    def reg():  return r.choice(data_regs)
    def rdst(): return 0 if r.random() < 0.05 else reg()   # sometimes write x0 on purpose
    def val():  return r.choice([0, 1, -1, 0x7FFFFFFF, -0x80000000, r.randrange(-2048, 2048),
                                 r.getrandbits(32)])
    p = []
    # load the memory base and random starting values (lui + addi = li)
    def li(rd, v):
        v &= M32; lo = sext(v, 12); hi = ((v - lo) >> 12) & 0xFFFFF
        p.append(('lui', rd, hi)); p.append(('addi', rd, rd, lo))
    li(BASE_REG, BASE_ADDR)
    for rd in r.sample(data_regs, 12):
        li(rd, val())

    def filler():
        c = r.random()
        if c < 0.30: return (r.choice(list(R_OPS)), rdst(), reg(), reg())
        if c < 0.50: return (r.choice(list(I_OPS)), rdst(), reg(), r.randrange(-2048, 2048))
        if c < 0.62: return (r.choice(list(SH_OPS)), rdst(), reg(), r.randrange(32))
        if c < 0.70: return (r.choice(['lui', 'auipc']), rdst(), r.getrandbits(20))
        if c < 0.85:
            k = r.choice(list(ST)); n = SIZE[k]
            return (k, reg(), BASE_REG, r.randrange(-BASE_ADDR, MEM_BYTES - BASE_ADDR - n + 1, n))
        k = r.choice(list(LD)); n = SIZE[k]
        return (k, rdst(), BASE_REG, r.randrange(-BASE_ADDR, MEM_BYTES - BASE_ADDR - n + 1, n))

    while len(p) < length:
        c = r.random()
        if c < 0.70:
            p.append(filler())
        elif c < 0.85:                              # forward branch over 0-4 instructions
            skip = r.randrange(5)
            a = reg(); b = a if r.random() < 0.25 else reg()
            p.append((r.choice(list(BR)), a, b, 4 * (skip + 1)))
            p += [filler() for _ in range(skip)]
        elif c < 0.93:                              # jal forward
            skip = r.randrange(4)
            p.append(('jal', rdst(), 4 * (skip + 1)))
            p += [filler() for _ in range(skip)]
        else:                                       # auipc + jalr forward (sometimes odd target)
            skip = r.randrange(4); t = reg()
            p.append(('auipc', t, 0))
            p.append(('jalr', rdst(), t, 4 + 4 * (skip + 1) + r.choice([0, 0, 1])))
            p += [filler() for _ in range(skip)]
    p.append(('end',))
    assert len(p) <= 256, "program too big for instruction memory"
    return p

def write(name, prog):
    x, mem = run(prog)
    with open(name + '.hex', 'w') as f:
        f.writelines(f'{encode(i):08x}\n' for i in prog)
    with open(name + '.reg', 'w') as f:
        f.writelines(f'@{i:x} {v:08x}   // x{i}\n' for i, v in enumerate(x) if v)
    with open(name + '.mem', 'w') as f:
        words = [int.from_bytes(mem[a:a + 4], 'little') for a in range(0, MEM_BYTES, 4)]
        f.write('// expected data memory (unlisted words = 0)\n')
        f.writelines(f'@{i:x} {w:08x}   // address 0x{i*4:x}\n' for i, w in enumerate(words) if w)

if __name__ == '__main__':
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 100
    first = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    out = sys.argv[3] if len(sys.argv) > 3 else 'tests/random'
    os.makedirs(out, exist_ok=True)
    for s in range(first, first + count):
        write(os.path.join(out, f'rand_{s}'), gen(s))
    print(f'generated {count} random tests in {out}/ (seeds {first}-{first + count - 1})')
