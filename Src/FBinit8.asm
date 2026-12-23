MAIL_BASE  = $B880
MAIL_WRITE = $20
MAIL_TAGS  = $8
Allocate_Buffer       = $00040001
Set_Physical_Display  = $00048003
Set_Virtual_Buffer    = $00048004
Set_Depth             = $00048005
Set_Virtual_Offset    = $00048009
Set_Palette           = $0004800B

SCREEN_X       = 640
SCREEN_Y       = 480
BITS_PER_PIXEL = 8

FB_Init:
  mov r1,r0
  mov r0,FB_STRUCT and $FF
  orr r0,FB_STRUCT and $FF00
  orr r0,FB_STRUCT and $FF0000
  orr r0,FB_STRUCT and $FF000000
  orr r0,$C0000000
  orr r0,MAIL_TAGS

  orr r1,MAIL_BASE and $00FF
  orr r1,MAIL_BASE and $FF00
  orr r1,MAIL_WRITE

mb_full:
  ldr r2,[r1,#-8]
  tst r2,$80000000
  bne mb_full
  str r0,[r1]

mb_empty:
  ldr r2,[r1,#-8]
  tst r2,$40000000
  bne mb_empty
  ldr r2,[r1,#-32]

wait_fb:
  ldr r0,[FB_POINTER]
  cmp r0,#0
  beq wait_fb
  bx lr

align 16
FB_STRUCT:
  dw FB_STRUCT_END - FB_STRUCT
  dw $00000000
  dw Set_Physical_Display
  dw $00000008
  dw $00000008
  dw SCREEN_X
  dw SCREEN_Y

  dw Set_Virtual_Buffer
  dw $00000008
  dw $00000008
  dw SCREEN_X
  dw SCREEN_Y

  dw Set_Depth
  dw $00000004
  dw $00000004
  dw BITS_PER_PIXEL

  dw Set_Virtual_Offset
  dw $00000008
  dw $00000008
FB_OFFSET_X:
  dw 0
FB_OFFSET_Y:
  dw 0

  dw Set_Palette
  dw $00000018
  dw $00000018
  dw 0
  dw 4
FB_PAL:
  dw $00000000,$FFFFFFFF,$FF333333,$FF0A9FFF

  dw Allocate_Buffer
  dw $00000008
  dw $00000008
FB_POINTER:
  dw 0
  dw 0

dw $00000000
FB_STRUCT_END:
