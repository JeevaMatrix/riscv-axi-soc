// This specifies the operation based on the opcode
// Determines ALUOp and control signals (pure combinational)

module control_unit (
    input  [6:0] opcode,
    output reg   Branch,
    output reg   MemRead,
    output reg   MemtoReg,
    output reg   MemWrite,
    output reg   ALUSrc,
    output reg   RegWrite,
    output reg   LUI_en,
    output reg   AUIPC_en,
    output reg   JAL_en,
    output reg   JALr_en,
    output reg [1:0] ALUOp
);

    always @(*) begin
        // default safe values
        {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
         Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
            = 12'b0000000000_00;

        case (opcode)

            7'b0110011: // R-type
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b0010000000_10;

            7'b0010011: // I-type
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b1010000000_10;

            7'b0000011: // LOAD
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b1111000000_00;

            7'b0100011: // STORE
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b1000100000_00;

            7'b1100011: // BEQ
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b0000010000_01;

            7'b0110111: // LUI
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b0010001000_00;

            7'b0010111: // AUIPC
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b0010000100_10;

            7'b1101111: // JAL
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b1000000110_10;

            7'b1100111: // JALR
                {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite,
                 Branch, LUI_en, AUIPC_en, JAL_en, JALr_en, ALUOp}
                    = 12'b1000000001_10;

        endcase
    end

endmodule
