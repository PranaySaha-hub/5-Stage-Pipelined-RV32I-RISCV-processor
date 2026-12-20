#!/bin/sh
# Rebuilds the rv32ui .hex/.data files from riscv-tests (needs clang + ld.lld with RISC-V support).
#   git clone https://github.com/riscv-software-src/riscv-tests.git
#   sh env/build_rv32ui.sh path/to/riscv-tests
RT=${1:-riscv-tests}
for f in $RT/isa/rv32ui/*.S; do
  t=$(basename $f .S); case $t in fence_i|ma_data) continue;; esac   # need self-modifying code / traps
  clang --target=riscv32 -march=rv32i -mabi=ilp32 -nostdlib -I env -I $RT/isa/macros/scalar -c $f -o /tmp/$t.o
  ld.lld -T env/link.ld --no-check-sections /tmp/$t.o -o /tmp/$t.elf
  llvm-objcopy -O binary -j .text /tmp/$t.elf /tmp/$t.text.bin
  llvm-objcopy -O binary -j .data /tmp/$t.elf /tmp/$t.data.bin
  python3 -c "
import sys
for src,dst in [('/tmp/$t.text.bin','$t.hex'),('/tmp/$t.data.bin','$t.data')]:
    d=open(src,'rb').read(); d+=b'\0'*(-len(d)%4)
    w=[int.from_bytes(d[i:i+4],'little') for i in range(0,len(d),4)]
    open(dst,'w').write(''.join(f'{x:08x}\n' for x in w) if w else '// no initial data\n')"
done
