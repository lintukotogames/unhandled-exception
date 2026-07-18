grammar Janzasm;

program: programLine* EOF;

programLine : (label_definition NEWLINE) | (label_definition? instruction NEWLINE) | NEWLINE ;

instruction
	: org
	| add
	| and
	| beq
	| bge
	| bgt
	| ble
	| blt
	| bne
	| bnz
	| bz
	| call
	| cmp
	| dec
	| hlt
	| inc
	| inp
	| inpz
	| jmp
	| ld
	| nop
	| not
	| or
	| outp
	| outpz
	| ret
	| rol
	| ror
	| shl
	| shr
	| sub
	| xor
	| db
	| dw
	| ds
	| unknownInstruction
	;

unknownInstruction
	: ID { throw new InvalidOperationException($"Unknown instruction: '{$ID.text}'"); }
	;

org
	: ORG_DIRECTIVE immediate
	;

add
	: ADD (cpu_register_16 | cpu_register_8 | indirect) COMMA (cpu_register_16 | cpu_register_8 | indirect)
	;

indirect
	: LBRACKET (cpu_register_16 | cpu_register_8) RBRACKET
	;

immediate
	: NUMBER | HEX_NUMBER | BINARY_NUMBER
	;

register
	: cpu_register_16 | cpu_register_8 | PROGRAM_COUNTER
	;

label_definition
	: ID COLON
	;

label
	: ID
	;

call
	: CALL (cpu_register_16 | indirect | immediate | label)
	;

cmp
	: CMP (cpu_register_16 | cpu_register_8 | indirect) COMMA (cpu_register_16 | cpu_register_8 | indirect)
	;

ld
	: LD (cpu_register_16 | cpu_register_8 | indirect | immediate | label) COMMA (cpu_register_16 | cpu_register_8 | indirect)
	; 

db
	: DB (immediate (COMMA immediate)*)?
	;
 
dec
	: DEC (cpu_register_16 | cpu_register_8 | indirect)
	;

dw
	: DW (immediate (COMMA immediate)*)?
	;

ds
	: DS STRINGLITERAL
	;

hlt
	: HLT
	;

inc
	: INC (cpu_register_16 | cpu_register_8 | indirect)
	;

inp
	: INP cpu_register_8 COMMA (cpu_register_8 | indirect)
	;

inpz
	: INPZ cpu_register_8 COMMA cpu_register_16
	;

jmp
	: JMP (indirect | immediate | label | cpu_register_16)
	;

nop
	: NOP
	;

outp
	: OUTP (cpu_register_16 | cpu_register_8 | indirect) COMMA cpu_register_8
	;

outpz
	: OUTPZ cpu_register_16 COMMA cpu_register_8
	;

ret
	: RET
	;

sub
	: SUB (cpu_register_16 | cpu_register_8 | indirect) COMMA (cpu_register_16 | cpu_register_8 | indirect)
	;

bz
	: BZ (cpu_register_16 | cpu_register_8 | indirect)? COMMA (cpu_register_16 | immediate | label)
	;

bnz
	: BNZ (cpu_register_16 | cpu_register_8 | indirect)? COMMA (cpu_register_16 | label)
	;

beq
	: BEQ (cpu_register_16 | immediate | label)
	;

bne
	: BNE (cpu_register_16 | immediate | label)
	;

blt
	: BLT (cpu_register_16 | immediate | label)
	;

bgt
	: BGT (cpu_register_16 | immediate | label)
	;

bge
	: BGE (cpu_register_16 | immediate | label)
	;
	
ble
	: BLE (cpu_register_16 | immediate | label)
	;

and
	: AND (cpu_register_16 | cpu_register_8 | indirect) COMMA (cpu_register_16 | cpu_register_8 | indirect)
	;


not
	: NOT (cpu_register_16 | cpu_register_8 | indirect)
	;

or
	: OR (cpu_register_16 | cpu_register_8 | indirect | immediate) COMMA (cpu_register_16 | cpu_register_8 | indirect)
	;

xor
	: XOR (cpu_register_16 | cpu_register_8 | indirect | immediate) COMMA (cpu_register_16 | cpu_register_8 | indirect)
	;	

rol
	: ROL (cpu_register_16 | cpu_register_8)
	;

ror
	: ROR (cpu_register_16 | cpu_register_8)
	;

shl
	: SHL (cpu_register_16 | cpu_register_8)
	;

shr
	: SHR (cpu_register_16 | cpu_register_8)
	;


cpu_register_16
	: CPU_REGISTER_16
	;

cpu_register_8
	: CPU_REGISTER_8
	;

hex_number
	: HEX_NUMBER
	;

binary_number
	: BINARY_NUMBER
	;

stringliteral
	: STRINGLITERAL
	;


ADD : 'add' ;
AND : 'and' ;
BEQ : 'beq' ;
BNE : 'bne' ;
BNZ : 'bnz' ;
BZ : 'bz' ;
BLT : 'blt' ;
BGT : 'bgt' ;
BGE : 'bge' ;
BLE : 'ble' ;
CALL : 'call' ;
CMP : 'cmp' ;
DEC : 'dec' ;
HLT: 'hlt' ;
INC : 'inc' ;
INP : 'inp' ;
INPZ : 'inpz' ;
JMP : 'jmp' ;
LD : 'ld' ;
NOP : 'nop' ;
NOT : 'not' ;
OR  : 'or' ;
OUTP : 'outp' ;
OUTPZ : 'outpz' ;
RET : 'ret' ;
ROL : 'rol' ;
ROR : 'ror' ;
SHL : 'shl' ;
SHR : 'shr' ;
SUB : 'sub' ;
XOR : 'xor' ;

DB : 'db' ;
DS : 'ds' ;
DW : 'dw' ;

COMMENT : ';' ~[\r\n]*;

COLON : ':' ;
SEMICOLON : ';' ;
COMMA : ',' ;
LBRACKET : '[' ;
RBRACKET : ']' ;

CPU_REGISTER_16 : 'r0' | 'r1' | 'r2' | 'r3' | 'r4' | 'r5' | 'r6' | 'r7' ;
CPU_REGISTER_8 : 'b0' | 'b1' | 'b2' | 'b3' | 'b4' | 'b5' | 'b6' | 'b7' ;
PROGRAM_COUNTER : 'pc' ;

ORG_DIRECTIVE: '.org' ;


STRINGLITERAL : '"' (~["\\\r\n] | '\\' .)* '"' ;

ID : [a-zA-Z_][a-zA-Z0-9_]* ;

NUMBER : [0-9]+ ;

HEX_NUMBER : '0x' [0-9a-fA-F]+ ;

BINARY_NUMBER : '0b' [01]+ ;

NEWLINE : ('\r'? '\n')+ ;

WS : [ \t]+ -> channel (HIDDEN) ;
