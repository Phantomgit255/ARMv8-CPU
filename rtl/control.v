`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 03:09:02 PM
// Design Name: 
// Module Name: control
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
`define OPCODE_ANDREG 11'b10001011000
`define OPCODE_ORRREG 11'b10101010000
`define OPCODE_ADDREG 11'b10001011000
`define OPCODE_SUBREG 11'b11001011000
`define OPCODE_ADDIMM 11'b1001000100?
`define OPCODE_SUBIMM 11'b1101000100?
`define OPCODE_MOVZ   11'b110100101??
`define OPCODE_B      11'b000101?????
`define OPCODE_CBZ    11'b10110100???
`define OPCODE_LDUR   11'b11111000010
`define OPCODE_STUR   11'b11111000000
`define OPCODE_EOR    11'b11001010000

module control(
    output reg Reg2Loc,
    output reg ALUSrc,
    output reg MemtoReg,
    output reg RegWrite,
    output reg MemRead,
    output reg MemWrite,
    output reg Branch,
    output reg Uncondbranch,
    output reg[3:0] ALUOp,
    output reg[2:0] SignOp,
    input [10:0] opcode

    );
always@(*) begin
    Reg2Loc = 0;
    ALUSrc = 0;
    MemtoReg = 0;
    RegWrite = 0;
    MemRead = 0;
    MemWrite = 0;
    Branch = 0;
    Uncondbranch = 0;
    ALUOp = 4'b0000;
    SignOp = 3'b000;
    
    casez(opcode)
          
        // LDUR
        11'b11111000010: begin
            SignOp   = 3'b001;
            MemRead  = 1;
            ALUOp    = 4'b0010;
            MemtoReg = 1;
            ALUSrc   = 1;
            RegWrite = 1;
        end

        // STUR
        11'b11111000000: begin
            SignOp   = 3'b001;
            Reg2Loc  = 1;
            ALUOp    = 4'b0010;
            MemWrite = 1;
            ALUSrc   = 1;
        end

        // ADD (R-Type)
        11'b10001011000: begin
            ALUOp    = 4'b0010;
            RegWrite = 1;
        end

        // SUB (I-Type)
        11'b1101000100?: begin
            SignOp   = 2'b00;
            ALUOp    = 4'b0110;
            ALUSrc   = 1;
            RegWrite = 1;
        end
        
        //ADD (I-Type)
        11'b1001000100?: begin
            SignOp = 3'b000;
            ALUOp = 4'b0010;
            ALUSrc = 1;
            RegWrite = 1;
        end
        // AND (R-Type)
        11'b10001010000: begin
            ALUOp    = 4'b0000;
            RegWrite = 1;
        end
        
        //SUB (R-Type)
        11'b11001011000: begin
            ALUOp = 4'b0110;
            RegWrite = 1;
        end

        // ORR (R-Type)
        11'b10101010000: begin
            ALUOp    = 4'b0001;
            RegWrite = 1;
        end

        // CBZ
        11'b10110100???: begin
            SignOp  = 3'b010;
            Reg2Loc = 1;
            Branch  = 1;
            ALUOp   = 4'b0111;
        end

        // B (Unconditional Branch)
        11'b000101?????: begin
            SignOp       = 3'b011;
            Reg2Loc      = 1;
            Uncondbranch = 1;
        end
       //MOVZ
       11'b110100101??: begin
        SignOp = 3'b100;
        ALUOp = 4'b0111;
        ALUSrc = 1;
        RegWrite = 1;
      end
      //EOR
      11'b11001010000: begin
        RegWrite = 1;
        ALUOp = 4'b0011;
       end
        // Undefined opcodes
        default: begin
            Reg2Loc      = 0;
            ALUSrc       = 0;
            MemtoReg     = 0;
            RegWrite     = 0;
            MemRead      = 0;
            MemWrite     = 0;
            Branch       = 0;
            Uncondbranch = 0;
            ALUOp        = 4'b0000;
            SignOp       = 2'b00;
        end
      endcase
 end
endmodule
