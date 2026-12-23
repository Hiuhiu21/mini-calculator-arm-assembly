format binary as 'img'

BASE        = $3F000000
KEY_COUNT   = 19

ST_VAL_A    = 0
ST_VAL_B    = 4
ST_OP       = 8
ST_RES      = 12
ST_ERR      = 16
ST_PH       = 20
ST_HAS_B    = 24
ST_ONCE     = 28
ST_WAS      = 32
ST_PREV     = 36
ST_SEL      = 40
ST_DOT      = 44
ST_NEG      = 48
ST_PREV2    = 52

org $8000
mov sp, $1000

mrc p15, 0, r0, c0, c0, 5
ands r0, #3
bne CoreLoop

mov r0, BASE
bl FB_Init
mov r1, $FF
orr r1, $FF00
orr r1, $FF0000
orr r1, $3F000000
and r0, r1
mov r2, FB_POINTER and $FF
orr r2, FB_POINTER and $FF00
orr r2, FB_POINTER and $FF0000
orr r2, FB_POINTER and $FF000000
str r0, [r2]
mov r7, r0

GPIO_OFFSET = $200000
mov r10, BASE
orr r10, GPIO_OFFSET
ldr r0, [r10]
bic r0, r0, $38000000
str r0, [r10]
ldr r0, [r10, #4]
bic r0, r0, #$3F
str r0, [r10, #4]
ldr r0, [r10, #8]
bic r0, r0, $7000
bic r0, r0, $38000
orr r0, r0, $1000
orr r0, r0, $8000
str r0, [r10, #8]

mov r0, #2
str r0, [r10, #$94]
mov r0, #150
pud1:
  subs r0, #1
  bne pud1
mov r0, $200
orr r0, $400
orr r0, $800
str r0, [r10, #$98]
mov r0, #150
pud2:
  subs r0, #1
  bne pud2
mov r0, #0
str r0, [r10, #$94]
str r0, [r10, #$98]

push {r0-r11}
mov r0, BASE
mov r1, $70000
orr r1, $0A100
orr r1, $00020
bl TIMER
pop {r0-r11}

mov r0, r7
mov r8, SCREEN_X
mov r9, SCREEN_Y
mul r8, r9, r8
mov r1, #0
cls_loop:
  strb r1, [r0]
  add r0, r0, #1
  subs r8, r8, #1
  bne cls_loop

mov r9, StateBase and $FF
orr r9, StateBase and $FF00
orr r9, StateBase and $FF0000
orr r9, StateBase and $FF000000

bl clear_state

bl joy_set_p2
ldr r4, [r10, #52]
str r4, [r9, #ST_PREV2]
bl joy_set_p1
ldr r4, [r10, #52]
str r4, [r9, #ST_PREV]

run:
  mov r8, #0

  bl joy_set_p1
  ldr r4, [r10, #52]
  ldr r5, [r9, #ST_PREV]
  str r4, [r9, #ST_PREV]

  tst r5, $400
  beq noLeft
  tst r4, $400
  bne noLeft
  mov r1, NavLeft and $FF
  orr r1, NavLeft and $FF00
  orr r1, NavLeft and $FF0000
  orr r1, NavLeft and $FF000000
  bl move_sel
  mov r8, #1
noLeft:

  tst r5, $800
  beq noUp
  tst r4, $800
  bne noUp
  mov r1, NavUp and $FF
  orr r1, NavUp and $FF00
  orr r1, NavUp and $FF0000
  orr r1, NavUp and $FF000000
  bl move_sel
  mov r8, #1
noUp:

  tst r5, $200
  beq noPress
  tst r4, $200
  bne noPress
  ldr r0, [r9, #ST_SEL]
  mov r1, Keys and $FF
  orr r1, Keys and $FF00
  orr r1, Keys and $FF0000
  orr r1, Keys and $FF000000
  add r1, r1, r0
  ldrb r0, [r1]
  bl press
  bl Draw_Display
  mov r8, #1
noPress:

  bl joy_set_p2
  ldr r4, [r10, #52]
  ldr r5, [r9, #ST_PREV2]
  str r4, [r9, #ST_PREV2]
  bl joy_set_p1

  tst r5, $400
  beq noRight
  tst r4, $400
  bne noRight
  mov r1, NavRight and $FF
  orr r1, NavRight and $FF00
  orr r1, NavRight and $FF0000
  orr r1, NavRight and $FF000000
  bl move_sel
  mov r8, #1
noRight:

  tst r5, $800
  beq noDown
  tst r4, $800
  bne noDown
  mov r1, NavDown and $FF
  orr r1, NavDown and $FF00
  orr r1, NavDown and $FF0000
  orr r1, NavDown and $FF000000
  bl move_sel
  mov r8, #1
noDown:

shown:
  ldr r0, [r9, #ST_ONCE]
  cmp r0, #0
  bne notFirst
  mov r0, #1
  str r0, [r9, #ST_ONCE]
  push {r8}
  bl paint_all
  pop {r8}
  b afterPaint
notFirst:
  cmp r8, #0
  beq run
  push {r8}
  ldr r4, [r9, #ST_WAS]
  ldr r0, [r9, #ST_SEL]
  cmp r4, r0
  beq sameSel
  mov r8, #0
  bl draw_key
  ldr r4, [r9, #ST_SEL]
  mov r8, #1
  bl draw_key
  ldr r0, [r9, #ST_SEL]
  str r0, [r9, #ST_WAS]
sameSel:
  pop {r8}
afterPaint:
  cmp r8, #0
  beq run
  push {r0-r11}
  mov r0, BASE
  mov r1, $24000
  orr r1, $00900
  orr r1, $000F0
  bl TIMER
  pop {r0-r11}
  b run

CoreLoop:
  b CoreLoop

joy_set_p1:
  mov r0, $01000000
  str r0, [r10, #28]
  mov r0, $02000000
  str r0, [r10, #40]
  mov r0, #200
  lsl r0, #2
joy_w1:
  subs r0, r0, #1
  bne joy_w1
  bx lr

joy_set_p2:
  mov r0, $02000000
  str r0, [r10, #28]
  mov r0, $01000000
  str r0, [r10, #40]
  mov r0, #200
  lsl r0, #2
joy_w2:
  subs r0, r0, #1
  bne joy_w2
  bx lr

move_sel:
  ldr r0, [r9, #ST_SEL]
  add r1, r1, r0
  ldrb r0, [r1]
  str r0, [r9, #ST_SEL]
  bx lr

clear_state:
  mov r0, #0
  str r0, [r9, #ST_VAL_A]
  str r0, [r9, #ST_VAL_B]
  str r0, [r9, #ST_OP]
  str r0, [r9, #ST_RES]
  str r0, [r9, #ST_ERR]
  str r0, [r9, #ST_PH]
  str r0, [r9, #ST_HAS_B]
  str r0, [r9, #ST_DOT]
  str r0, [r9, #ST_NEG]
  bx lr

press:
  push {r4, lr}

  cmp r0, #$43
  bne pr_chk_bs
  bl clear_state
  b pr_end

pr_chk_bs:
  cmp r0, #$3C
  bne pr_chk_dot
  ldr r2, [r9, #ST_PH]
  cmp r2, #2
  bne pr_bs_01
  bl clear_state
  b pr_end
pr_bs_01:
  cmp r2, #1
  beq pr_bs_p1
  ldr r0, [r9, #ST_VAL_A]
  ldr r2, [r9, #ST_DOT]
  ldr r3, [r9, #ST_NEG]
  bl Backspace_Fixed
  str r0, [r9, #ST_VAL_A]
  str r2, [r9, #ST_DOT]
  str r3, [r9, #ST_NEG]
  b pr_end
pr_bs_p1:
  ldr r2, [r9, #ST_HAS_B]
  cmp r2, #0
  beq pr_bs_back_p0
  ldr r0, [r9, #ST_VAL_B]
  ldr r2, [r9, #ST_DOT]
  ldr r3, [r9, #ST_NEG]
  orr r1, r0, r2
  orr r1, r1, r3
  cmp r1, #0
  beq pr_bs_clear_b
  bl Backspace_Fixed
  str r0, [r9, #ST_VAL_B]
  str r2, [r9, #ST_DOT]
  str r3, [r9, #ST_NEG]
  b pr_end
pr_bs_clear_b:
  mov r0, #0
  str r0, [r9, #ST_HAS_B]
  b pr_end
pr_bs_back_p0:
  mov r0, #0
  str r0, [r9, #ST_OP]
  str r0, [r9, #ST_PH]
  str r0, [r9, #ST_DOT]
  ldr r1, [r9, #ST_VAL_A]
  cmp r1, #0
  bge pr_bs_p0_pos
  mov r0, #1
pr_bs_p0_pos:
  str r0, [r9, #ST_NEG]
  b pr_end

pr_chk_dot:
  cmp r0, #$2E
  bne pr_chk_neg
  ldr r2, [r9, #ST_PH]
  cmp r2, #2
  bne pr_dot_01
  bl clear_state
  mov r0, #1
  str r0, [r9, #ST_DOT]
  b pr_end
pr_dot_01:
  ldr r1, [r9, #ST_DOT]
  cmp r1, #0
  bne pr_end
  mov r0, #1
  str r0, [r9, #ST_DOT]
  cmp r2, #1
  bne pr_end
  str r0, [r9, #ST_HAS_B]
  b pr_end

pr_chk_neg:
  cmp r0, #$4E
  bne pr_chk_digit
  ldr r2, [r9, #ST_PH]
  cmp r2, #2
  beq pr_neg_p2
  cmp r2, #1
  beq pr_neg_p1
  ldr r3, [r9, #ST_NEG]
  eor r3, r3, #1
  str r3, [r9, #ST_NEG]
  ldr r0, [r9, #ST_VAL_A]
  mov r1, #0
  sub r0, r1, r0
  str r0, [r9, #ST_VAL_A]
  b pr_end
pr_neg_p1:
  mov r0, #1
  str r0, [r9, #ST_HAS_B]
  ldr r3, [r9, #ST_NEG]
  eor r3, r3, #1
  str r3, [r9, #ST_NEG]
  ldr r0, [r9, #ST_VAL_B]
  mov r1, #0
  sub r0, r1, r0
  str r0, [r9, #ST_VAL_B]
  b pr_end
pr_neg_p2:
  ldr r1, [r9, #ST_ERR]
  cmp r1, #0
  bne pr_end
  ldr r4, [r9, #ST_RES]
  bl clear_state
  mov r1, #0
  sub r4, r1, r4
  str r4, [r9, #ST_VAL_A]
  cmp r4, #0
  bge pr_end
  mov r0, #1
  str r0, [r9, #ST_NEG]
  b pr_end

pr_chk_digit:
  cmp r0, #$30
  bcc pr_chk_eq
  cmp r0, #$3A
  bcs pr_chk_eq
  sub r4, r0, #$30
  ldr r2, [r9, #ST_PH]
  cmp r2, #2
  bne pr_dig_01
  bl clear_state
  mov r0, #0
  mov r1, r4
  mov r2, #0
  mov r3, #0
  bl Append_Fixed_Digit
  str r0, [r9, #ST_VAL_A]
  str r2, [r9, #ST_DOT]
  b pr_end
pr_dig_01:
  cmp r2, #1
  beq pr_dig_p1
  ldr r0, [r9, #ST_VAL_A]
  mov r1, r4
  ldr r2, [r9, #ST_DOT]
  ldr r3, [r9, #ST_NEG]
  bl Append_Fixed_Digit
  cmp r1, #0
  bne pr_end
  str r0, [r9, #ST_VAL_A]
  str r2, [r9, #ST_DOT]
  b pr_end
pr_dig_p1:
  ldr r0, [r9, #ST_VAL_B]
  mov r1, r4
  ldr r2, [r9, #ST_DOT]
  ldr r3, [r9, #ST_NEG]
  bl Append_Fixed_Digit
  cmp r1, #0
  bne pr_end
  str r0, [r9, #ST_VAL_B]
  str r2, [r9, #ST_DOT]
  mov r0, #1
  str r0, [r9, #ST_HAS_B]
  b pr_end

pr_chk_eq:
  cmp r0, #$3D
  bne pr_chk_bin
  ldr r2, [r9, #ST_PH]
  cmp r2, #1
  beq pr_do_eval
  cmp r2, #0
  bne pr_end
  ldr r0, [r9, #ST_VAL_A]
  str r0, [r9, #ST_RES]
  mov r1, #0
  str r1, [r9, #ST_ERR]
  str r1, [r9, #ST_DOT]
  str r1, [r9, #ST_NEG]
  mov r1, #2
  str r1, [r9, #ST_PH]
  b pr_end
pr_do_eval:
  bl eval_binary
  b pr_end

pr_chk_bin:
  mov r4, #0
  cmp r0, #$2B
  bne pr_op_sub
  mov r4, #1
  b pr_op_found
pr_op_sub:
  cmp r0, #$2D
  bne pr_op_mul
  mov r4, #2
  b pr_op_found
pr_op_mul:
  cmp r0, #$2A
  bne pr_op_div
  mov r4, #3
  b pr_op_found
pr_op_div:
  cmp r0, #$2F
  bne pr_end
  mov r4, #4
pr_op_found:
  ldr r2, [r9, #ST_PH]
  cmp r2, #2
  beq pr_bin_chain_p2
  cmp r2, #1
  bne pr_bin_set
  ldr r1, [r9, #ST_HAS_B]
  cmp r1, #0
  beq pr_bin_set
  bl eval_binary
pr_bin_chain_p2:
  ldr r1, [r9, #ST_ERR]
  cmp r1, #0
  bne pr_end
  ldr r0, [r9, #ST_RES]
  str r0, [r9, #ST_VAL_A]
pr_bin_set:
  str r4, [r9, #ST_OP]
  mov r0, #0
  str r0, [r9, #ST_VAL_B]
  str r0, [r9, #ST_HAS_B]
  str r0, [r9, #ST_ERR]
  str r0, [r9, #ST_DOT]
  str r0, [r9, #ST_NEG]
  mov r0, #1
  str r0, [r9, #ST_PH]

pr_end:
  pop {r4, lr}
  bx lr

eval_binary:
  push {lr}
  ldr r0, [r9, #ST_VAL_A]
  ldr r1, [r9, #ST_VAL_B]
  ldr r2, [r9, #ST_OP]
  cmp r2, #1
  beq ev_add
  cmp r2, #2
  beq ev_sub
  cmp r2, #3
  beq ev_mul
  cmp r2, #4
  beq ev_div
  mov r1, #0
  b ev_store
ev_add:
  bl Op_Add
  b ev_store
ev_sub:
  bl Op_Sub
  b ev_store
ev_mul:
  bl Op_Mul
  b ev_store
ev_div:
  bl Op_Div
ev_store:
  str r0, [r9, #ST_RES]
  str r1, [r9, #ST_ERR]
  mov r2, #0
  str r2, [r9, #ST_DOT]
  str r2, [r9, #ST_NEG]
  mov r2, #2
  str r2, [r9, #ST_PH]
  pop {lr}
  bx lr

drawbig:
  mov r4, r5
  lsl r4, #6
  add r5, r1, r4
  mov r4, #8
drow:
  mov r6, #8
dcol:
  ldrb r3, [r5]
  add r5, r5, #1
  cmp r3, #0
  beq dnext
  strb r3, [r0]
  strb r3, [r0, #1]
  add r0, r0, SCREEN_X
  strb r3, [r0]
  strb r3, [r0, #1]
  sub r0, r0, SCREEN_X
dnext:
  add r0, r0, #2
  sub r6, r6, #1
  cmp r6, #0
  bne dcol
  add r0, r0, SCREEN_X
  add r0, r0, SCREEN_X
  sub r0, r0, #16
  sub r4, r4, #1
  cmp r4, #0
  bne drow
  bx lr

fill:
  push {r0-r6, lr}
  mov r5, SCREEN_X
  mul r5, r1, r5
  add r5, r5, r0
  add r5, r5, r7
  mov r6, r3
fillRow:
  mov r1, r2
  mov r0, r5
fillCol:
  strb r8, [r0]
  add r0, r0, #1
  sub r1, r1, #1
  cmp r1, #0
  bne fillCol
  add r5, r5, SCREEN_X
  sub r6, r6, #1
  cmp r6, #0
  bne fillRow
  pop {r0-r6, lr}
  bx lr

putch:
  push {r0-r6, lr}
  mov r4, SCREEN_X
  mul r4, r1, r4
  add r4, r4, r0
  add r4, r4, r7
  mov r0, r4
  mov r1, Font and $FF
  orr r1, Font and $FF00
  orr r1, Font and $FF0000
  orr r1, Font and $FF000000
  bl drawbig
  pop {r0-r6, lr}
  bx lr

draw_key:
  push {r4-r6, lr}
  mov r6, r8
  mov r0, Pos and $FF
  orr r0, Pos and $FF00
  orr r0, Pos and $FF0000
  orr r0, Pos and $FF000000
  add r0, r0, r4
  ldrb r1, [r0]
  and r5, r1, #$F
  lsr r1, #4

  mov r0, r5
  mov r2, #80
  mul r0, r2, r0
  add r0, r0, #168
  mov r2, r0

  mov r0, r1
  mov r3, #76
  mul r1, r3, r0
  add r1, r1, #88
  mov r0, r2

  mov r3, Keys and $FF
  orr r3, Keys and $FF00
  orr r3, Keys and $FF0000
  orr r3, Keys and $FF000000
  add r3, r3, r4
  ldrb r4, [r3]

  mov r2, #64
  cmp r4, #$30
  bne dk_width_ok
  mov r2, #144
dk_width_ok:
  mov r3, #60

  cmp r6, #2
  beq dkFace
  sub r0, r0, #4
  sub r1, r1, #4
  add r2, r2, #8
  add r3, r3, #8
  mov r8, r6
  bl fill
  add r0, r0, #4
  add r1, r1, #4
  sub r2, r2, #8
  sub r3, r3, #8

dkFace:
  mov r8, #2
  cmp r5, #3
  bne dk_color_ok
  mov r8, #3
dk_color_ok:
  bl fill

  sub r2, r2, #16
  lsr r2, #1
  add r0, r0, r2
  add r1, r1, #22
  mov r5, r4
  bl putch
  pop {r4-r6, lr}
  bx lr

paint_all:
  push {r4, lr}
  bl Draw_Display
  mov r4, #0
paLoop:
  mov r8, #2
  ldr r0, [r9, #ST_SEL]
  cmp r4, r0
  bne paFace
  mov r8, #1
paFace:
  bl draw_key
  add r4, r4, #1
  cmp r4, #KEY_COUNT
  bne paLoop
  ldr r0, [r9, #ST_SEL]
  str r0, [r9, #ST_WAS]
  pop {r4, lr}
  bx lr

include "FBinit8.asm"
include "timer2_2Param.asm"
include "math.asm"
include "display.asm"

align 4
StateBase:
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 4
  dw 0
  dw 0
  dw 0

Keys:
  db $43, $3C, $4E, $2F
  db $37, $38, $39, $2A
  db $34, $35, $36, $2D
  db $31, $32, $33, $2B
  db $30, $2E, $3D

Pos:
  db $00, $01, $02, $03
  db $10, $11, $12, $13
  db $20, $21, $22, $23
  db $30, $31, $32, $33
  db $40, $42, $43

NavLeft:
  db  3,  0,  1,  2
  db  7,  4,  5,  6
  db 11,  8,  9, 10
  db 15, 12, 13, 14
  db 18, 16, 17

NavRight:
  db  1,  2,  3,  0
  db  5,  6,  7,  4
  db  9, 10, 11,  8
  db 13, 14, 15, 12
  db 17, 18, 16

NavUp:
  db 16, 16, 17, 18
  db  0,  1,  2,  3
  db  4,  5,  6,  7
  db  8,  9, 10, 11
  db 12, 14, 15

NavDown:
  db  4,  5,  6,  7
  db  8,  9, 10, 11
  db 12, 13, 14, 15
  db 16, 16, 17, 18
  db  0,  2,  3

align 4
Font:
  include "Font8x8.asm"
