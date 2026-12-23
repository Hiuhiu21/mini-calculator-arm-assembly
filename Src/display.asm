UIntToStr:
  push {r1-r5, lr}
  mov r5, r1
  cmp r0, #0
  bne uits_nonzero
  mov r2, #$30
  strb r2, [r5]
  add r5, r5, #1
  b uits_done
uits_nonzero:
  mov r4, #0
uits_div_loop:
  mov r1, #10
  bl UDiv32
  add r1, r1, #$30
  push {r1}
  add r4, r4, #1
  cmp r0, #0
  bne uits_div_loop
uits_pop_loop:
  pop {r1}
  strb r1, [r5]
  add r5, r5, #1
  sub r4, r4, #1
  cmp r4, #0
  bne uits_pop_loop
uits_done:
  mov r0, r5
  pop {r1-r5, lr}
  bx lr

FixedToStr:
  push {r1-r8, lr}
  mov r5, r1
  mov r6, r2
  mov r7, r3

  cmp r0, #0
  bge fts_nonneg
  mov r2, #$2D
  strb r2, [r5]
  add r5, r5, #1
  mov r2, #0
  sub r0, r2, r0
  b fts_split
fts_nonneg:
  cmp r7, #0
  beq fts_split
  mov r2, #$2D
  strb r2, [r5]
  add r5, r5, #1

fts_split:
  mov r1, #$2700
  orr r1, r1, #$10
  bl UDiv32
  mov r8, r1

  mov r1, r5
  bl UIntToStr
  mov r5, r0

  cmp r6, #0
  bne fts_typing_frac

  cmp r8, #0
  beq fts_null
  mov r2, #$2E
  strb r2, [r5]
  add r5, r5, #1

  add r3, r5, #3
  mov r0, r8
  mov r2, #4
fts_auto_loop:
  mov r1, #10
  bl UDiv32
  add r1, r1, #$30
  strb r1, [r3]
  sub r3, r3, #1
  sub r2, r2, #1
  cmp r2, #0
  bne fts_auto_loop

  add r3, r5, #3
fts_trim_loop:
  ldrb r1, [r3]
  cmp r1, #$30
  bne fts_trim_done
  sub r3, r3, #1
  b fts_trim_loop
fts_trim_done:
  add r5, r3, #1
  b fts_null

fts_typing_frac:
  mov r2, #$2E
  strb r2, [r5]
  add r5, r5, #1
  sub r7, r6, #1
  cmp r7, #0
  beq fts_null

  add r3, r5, #3
  mov r0, r8
  mov r2, #4
fts_type_loop:
  mov r1, #10
  bl UDiv32
  add r1, r1, #$30
  strb r1, [r3]
  sub r3, r3, #1
  sub r2, r2, #1
  cmp r2, #0
  bne fts_type_loop
  add r5, r5, r7

fts_null:
  mov r2, #0
  strb r2, [r5]
  mov r0, r5
  pop {r1-r8, lr}
  bx lr

Draw_Str:
  push {r0-r5, lr}
ds_loop:
  cmp r3, #0
  beq ds_end
  ldrb r5, [r2]
  add r2, r2, #1
  cmp r5, #0
  beq ds_end
  bl putch
  add r0, r0, #16
  sub r3, r3, #1
  b ds_loop
ds_end:
  pop {r0-r5, lr}
  bx lr

Draw_Display:
  push {r0-r6, r8, lr}

  mov r0, #164
  mov r1, #8
  mov r2, #312
  mov r3, #72
  mov r8, #1
  bl fill
  mov r0, #168
  mov r1, #12
  mov r2, #304
  mov r3, #64
  mov r8, #2
  bl fill

  mov r6, StateBase and $FF
  orr r6, StateBase and $FF00
  orr r6, StateBase and $FF0000
  orr r6, StateBase and $FF000000

  mov r4, DispBuf and $FF
  orr r4, DispBuf and $FF00
  orr r4, DispBuf and $FF0000
  orr r4, DispBuf and $FF000000

  ldr r2, [r6, #ST_PH]
  cmp r2, #2
  beq dd_phase2
  cmp r2, #1
  beq dd_phase1

dd_phase0:
  ldr r0, [r6, #ST_VAL_A]
  mov r1, r4
  ldr r2, [r6, #ST_DOT]
  ldr r3, [r6, #ST_NEG]
  bl FixedToStr
  mov r0, #176
  mov r1, #20
  mov r2, r4
  mov r3, #18
  bl Draw_Str
  b dd_done

dd_phase1:
  ldr r0, [r6, #ST_VAL_A]
  mov r1, r4
  mov r2, #0
  mov r3, #0
  bl FixedToStr
  mov r1, #$20
  strb r1, [r0]
  add r0, r0, #1
  ldr r2, [r6, #ST_OP]
  mov r3, OpChars and $FF
  orr r3, OpChars and $FF00
  orr r3, OpChars and $FF0000
  orr r3, OpChars and $FF000000
  add r3, r3, r2
  ldrb r1, [r3]
  strb r1, [r0]
  add r0, r0, #1

  ldr r2, [r6, #ST_HAS_B]
  cmp r2, #0
  beq dd_p1_draw
  mov r1, #$20
  strb r1, [r0]
  add r0, r0, #1
  mov r1, r0
  ldr r0, [r6, #ST_VAL_B]
  ldr r2, [r6, #ST_DOT]
  ldr r3, [r6, #ST_NEG]
  bl FixedToStr
  b dd_p1_out
dd_p1_draw:
  mov r1, #0
  strb r1, [r0]
dd_p1_out:
  mov r0, #176
  mov r1, #20
  mov r2, r4
  mov r3, #18
  bl Draw_Str
  b dd_done

dd_phase2:
  ldr r2, [r6, #ST_ERR]
  cmp r2, #0
  bne dd_error

  ldr r2, [r6, #ST_OP]
  cmp r2, #0
  beq dd_p2_res
  ldr r0, [r6, #ST_VAL_A]
  mov r1, r4
  mov r2, #0
  mov r3, #0
  bl FixedToStr
  mov r1, #$20
  strb r1, [r0]
  add r0, r0, #1
  ldr r2, [r6, #ST_OP]
  mov r3, OpChars and $FF
  orr r3, OpChars and $FF00
  orr r3, OpChars and $FF0000
  orr r3, OpChars and $FF000000
  add r3, r3, r2
  ldrb r1, [r3]
  strb r1, [r0]
  add r0, r0, #1
  mov r1, #$20
  strb r1, [r0]
  add r0, r0, #1
  mov r1, r0
  ldr r0, [r6, #ST_VAL_B]
  mov r2, #0
  mov r3, #0
  bl FixedToStr
  mov r1, #$20
  strb r1, [r0]
  add r0, r0, #1
  mov r1, #$3D
  strb r1, [r0]
  add r0, r0, #1
  mov r1, #0
  strb r1, [r0]
  mov r0, #176
  mov r1, #20
  mov r2, r4
  mov r3, #18
  bl Draw_Str

dd_p2_res:
  ldr r0, [r6, #ST_RES]
  mov r1, r4
  mov r2, #0
  mov r3, #0
  bl FixedToStr
  mov r0, #176
  mov r1, #48
  mov r2, r4
  mov r3, #18
  bl Draw_Str
  b dd_done

dd_error:
  cmp r2, #1
  bne dd_err_ovfl
  mov r2, ErrDivStr and $FF
  orr r2, ErrDivStr and $FF00
  orr r2, ErrDivStr and $FF0000
  orr r2, ErrDivStr and $FF000000
  b dd_err_draw
dd_err_ovfl:
  mov r2, ErrOvflStr and $FF
  orr r2, ErrOvflStr and $FF00
  orr r2, ErrOvflStr and $FF0000
  orr r2, ErrOvflStr and $FF000000
dd_err_draw:
  mov r0, #176
  mov r1, #20
  mov r3, #18
  bl Draw_Str
  mov r2, ClearHintStr and $FF
  orr r2, ClearHintStr and $FF00
  orr r2, ClearHintStr and $FF0000
  orr r2, ClearHintStr and $FF000000
  mov r0, #176
  mov r1, #48
  mov r3, #18
  bl Draw_Str

dd_done:
  pop {r0-r6, r8, lr}
  bx lr

align 4
OpChars:
  db " +-*/"
align 4
ErrDivStr:
  db "ERR: DIV BY 0", 0
align 4
ErrOvflStr:
  db "ERR: OVERFLOW", 0
align 4
ClearHintStr:
  db "PRESS C TO CLEAR", 0
align 4
DispBuf:
  times 64 db 0
