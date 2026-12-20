// Minimal test environment for a core with no CSRs, traps or ecall.
// Pass: gp (x3) = 1.  Fail: gp = (failing test number << 1) | 1.
// Both then stop at the end marker  jal x0, 0  (0x0000006f).
#ifndef _ENV_MINIMAL_H
#define _ENV_MINIMAL_H
#define RVTEST_RV64U .macro init; .endm
#define RVTEST_RV32U .macro init; .endm
#define TESTNUM gp
#define RVTEST_CODE_BEGIN .text; .globl _start; _start: li gp, 0;
#define RVTEST_CODE_END
#define RVTEST_PASS li gp, 1; 1: j 1b;
#define RVTEST_FAIL sll gp, gp, 1; or gp, gp, 1; 1: j 1b;
#define RVTEST_DATA_BEGIN .data; .align 4;
#define RVTEST_DATA_END
#endif
