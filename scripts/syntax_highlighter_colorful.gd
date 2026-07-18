class_name SyntaxHighlighterColorful
extends SyntaxHighlighter

@export var instruction_color: Color = Color("#FFD700")     # Yellow - instructions
@export var comment_color: Color = Color("#606060")         # Dark gray - comments
@export var string_color: Color = Color("#FFA500")          # Orange - strings
@export var data_keyword_color: Color = Color("#00CC66")    # Green - db, dw, ds
@export var label_color: Color = Color("#808080")           # Gray - labels
@export var register16_color: Color = Color("#00FF00")      # Bright green - 16-bit registers (r0-r7)
@export var register8_color: Color = Color("#228B22")       # Dark green - 8-bit registers (b0-b7)
@export var immediate_color: Color = Color("#6699FF")       # Bluish - immediate values
@export var indirect_color: Color = Color("#FF8C00")        # Dark orange - indirect brackets
@export var directive_color: Color = Color("#808080")       # Gray - .org directive
@export var id_color: Color = Color("#808080")              # Gray - identifiers

var instructions = {
    # Single operand instructions
    "dec": instruction_color,
    "inc": instruction_color,
    "not": instruction_color,
    "rol": instruction_color,
    "ror": instruction_color,
    "shl": instruction_color,
    "shr": instruction_color,

    # Two operand instructions
    "add": instruction_color,
    "and": instruction_color,
    "sub": instruction_color,
    "xor": instruction_color,
    "or": instruction_color,
    
    # I/O instructions
    "inp": instruction_color,
    "inpz": instruction_color,
    "outp": instruction_color,
    "outpz": instruction_color,

    # Comparison and conditional branches
    "cmp": instruction_color,
    "beq": instruction_color,
    "bne": instruction_color,
    "bnz": instruction_color,
    "bz": instruction_color,
    "blt": instruction_color,
    "bgt": instruction_color,
    "bge": instruction_color,
    "ble": instruction_color,

    # Program flow
    "call": instruction_color,
    "jmp": instruction_color,
    "ret": instruction_color,
    "hlt": instruction_color,
    "nop": instruction_color,

    # Data trnsfer
    "ld": instruction_color,
}

var data_keywords = {
    "db": data_keyword_color,
    "dw": data_keyword_color,
    "ds": data_keyword_color,
}

var registers16 = {
    "r0": register16_color,
    "r1": register16_color,
    "r2": register16_color,
    "r3": register16_color,
    "r4": register16_color,
    "r5": register16_color,
    "r6": register16_color,
    "r7": register16_color,
}

var registers8 = {
    "b0": register8_color,
    "b1": register8_color,
    "b2": register8_color,
    "b3": register8_color,
    "b4": register8_color,
    "b5": register8_color,
    "b6": register8_color,
    "b7": register8_color,
}


func _get_line_syntax_highlighting(line: int) -> Dictionary:
    var result: Dictionary = {}
    var text: String = get_text_edit().get_line(line).to_lower()

    if text.is_empty():
        return result

    

    return result