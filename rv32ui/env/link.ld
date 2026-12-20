/* Harvard layout: code in instruction memory at 0, data in data memory at 0 */
SECTIONS {
  . = 0x0;  .text : { *(.text.init) *(.text*) }
  . = 0x0;  .data : { *(.data*) *(.sdata*) *(.bss*) *(.sbss*) }
}
