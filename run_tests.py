#!/usr/bin/env python3
"""
Compile the design once, run every test in a folder, print PASS/FAIL and a summary.

  python run_tests.py              # your own tests in tests/      (uses tb_self.sv)
  python run_tests.py --rv32ui     # official riscv-tests in rv32ui/ (uses tb_rv32ui.sv)

Options: --tests DIR  --rtl DIR  --tb FILE
RTL comes from rtl/ if that folder exists, else from the current folder.
Needs Icarus Verilog (iverilog, vvp) on the PATH.
"""
import argparse, glob, os, subprocess, sys

ap = argparse.ArgumentParser()
ap.add_argument('--rv32ui', action='store_true', help='run the official rv32ui tests')
ap.add_argument('--tests'); ap.add_argument('--rtl'); ap.add_argument('--tb')
a = ap.parse_args()
tdir = a.tests or ('rv32ui' if a.rv32ui else 'tests')
rtl  = a.rtl or ('rtl' if os.path.isdir('rtl') else '.')
tbn  = a.tb or ('tb_rv32ui.sv' if a.rv32ui else 'tb_self.sv')
tb   = os.path.join('tb', tbn) if os.path.isfile(os.path.join('tb', tbn)) else tbn

subprocess.run(['iverilog', '-g2012', '-I', rtl, '-o', 'sim_tests'] + glob.glob(os.path.join(rtl, '*.v')) + [tb], check=True)
tests = sorted(t[:-4] for t in glob.glob(os.path.join(tdir, '**', '*.hex'), recursive=True))
passed, failed = 0, []
for t in tests:
    out = subprocess.run(['vvp', '-n', 'sim_tests', f'+TEST={t}'], capture_output=True, text=True).stdout
    lines = [l for l in out.splitlines() if l.startswith(('PASS', 'FAIL'))]
    print(lines[-1] if lines else f'FAIL: {t} (no result)')
    if lines and lines[-1].startswith('PASS'): passed += 1
    else:
        failed.append(os.path.basename(t))
        for l in lines[:-1][:5]: print('   ', l)
print(f'\n{passed}/{len(tests)} tests PASS')
if failed: print('failing:', ', '.join(failed))
sys.exit(1 if failed else 0)
