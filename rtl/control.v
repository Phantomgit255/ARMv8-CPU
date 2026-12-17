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
`define OPCODE_ANDREG 11'b10001010000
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
    output reg Setflags,
    output reg BCond,
    output reg IsDiv,
    output reg IsMul,
    output reg DivSigned,
    input [10:0] opcode,
    input [5:0] funct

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
    Setflags = 0;
    BCond = 0;
    IsDiv = 0;
    IsMul = 0;
    DivSigned = 0;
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
                    // LDR (Unsigned Offset)
        11'b11111001010: begin
            SignOp   = 3'b101;
            MemRead  = 1;
            ALUOp    = 4'b0010;
            MemtoReg = 1;
            ALUSrc   = 1;
            RegWrite = 1;
        end

        // STR (Unsigned Offset)
        11'b11111001000: begin
            SignOp   = 3'b101;
            Reg2Loc  = 1;
            ALUOp    = 4'b0010;
            MemWrite = 1;
            ALUSrc   = 1;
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
      //SUBS (R-Type)
      11'b11101011000:begin
        ALUOp = 4'b0110;
        RegWrite = 1;
        Setflags = 1;
       end
       
       //B.Cond (Cond field=instructions[3:0], offset = CB format)
       11'b01010100???: begin
            BCond = 1;
            SignOp = 3'b010;
       end
       
       //ADDS (R-Type)
       11'b10101011000: begin
        ALUOp = 4'b0010;
        RegWrite = 1;
        Setflags = 1;
      end
      
      //ANDS (R-TYPE) with Rd=X31
      11'b11101010000: begin
        ALUOp = 4'b0000;
        RegWrite = 1;
        Setflags = 1;
     end
     
     11'b10011010110: case(funct)
        6'b001000: begin ALUOp = 4'b1000; RegWrite = 1; end //LSLV
        6'b001001: begin ALUOp = 4'b1001; RegWrite = 1; end //LSRV
        6'b001010: begin ALUOp = 4'b1010; RegWrite = 1; end //ASRV
        6'b000010:begin IsDiv = 1; DivSigned = 0 ; RegWrite =1; end //UDIV
        6'b000011:begin IsDiv = 1;DivSigned = 1; RegWrite = 1; end //SDIV
        
        default: ;
   endcase
    11'b10011011000: if(funct == 6'b011111) begin  //MUL
        ALUOp = 4'b1011; RegWrite = 1; IsMul = 1;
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
            IsMul = 0;
        end
      endcase
 end
endmodule
