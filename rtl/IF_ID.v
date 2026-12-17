`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/12/2026 02:16:50 PM
// Design Name: 
// Module Name: IF_ID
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

//- stall: Keep the existing instruction. Do not overwrite it.
//- flush: Invalidate the current instruction because it must not execute.
//- valid: Tells the rest of the pipeline whether the register contains a real instruction.

module IF_ID(
    input Clk,
    input reset,
    input stall,
    input flush,
    input [63:0] PC_in,
    input [31:0] Instruction_in,
    output reg [63:0] PC_out,
    output reg [31:0] Instruction_out,
    output reg valid
);

    always @(posedge Clk) begin
        if (reset) begin
            PC_out <= 64'd0;
            Instruction_out <= 32'd0;
            valid <= 1'b0;
        end
        else if (flush) begin
            Instruction_out <= 32'd0;
            valid <= 1'b0;
        end
        else if (!stall) begin
            PC_out <= PC_in;
            Instruction_out <= Instruction_in;
            valid <= 1'b1;
        end
    end

endmodule

module ID_EX(
    input Clk,
    input reset,
    input stall,
    input flush,
    input [63:0] PC_in,
    input [31:0] Instruction_in,
    input [63:0] ReadData1_in,
    input [63:0] ReadData2_in,
    input [63:0] Immediate_in,
    input [4:0] Rn_in,
    input [4:0] Rm_in,
    input [4:0] Rd_in,
    input [3:0] ALUOp_in,
    input ALUSrc_in,
    input RegWrite_in,
    input MemRead_in,
    input MemWrite_in,
    input MemtoReg_in,
    input Branch_in,
    input Uncondbranch_in,
    input Setflags_in,
    input BCond_in,
    input IsDiv_in,
    input IsMul_in,
    input DivSigned_in,
    input valid_in,
    
    output reg [63:0] PC_out,
    output reg [31:0] Instruction_out,
    output reg [63:0] ReadData1_out,
    output reg [63:0] ReadData2_out,
    output reg [63:0] Immediate_out,
    output reg [4:0] Rn_out,
    output reg [4:0] Rm_out,
    output reg [4:0] Rd_out,
    output reg [3:0] ALUOp_out,
    output reg ALUSrc_out,
    output reg RegWrite_out,
    output reg MemRead_out,
    output reg MemWrite_out,
    output reg MemtoReg_out,
    output reg Branch_out,
    output reg Uncondbranch_out,
    output reg Setflags_out,
    output reg BCond_out,
    output reg IsDiv_out,
    output reg IsMul_out,
    output reg DivSigned_out,
    output reg valid
);
    always@(posedge Clk) begin
        if(reset) begin
              PC_out <= 64'd0;
            Instruction_out <= 32'd0;
            ReadData1_out <= 64'd0;
            ReadData2_out <= 64'd0;
            Immediate_out <= 64'd0;

            Rn_out <= 5'd0;
            Rm_out <= 5'd0;
            Rd_out <= 5'd0;

            ALUOp_out <= 4'd0;
            ALUSrc_out <= 1'b0;
            RegWrite_out <= 1'b0;
            MemRead_out <= 1'b0;
            MemWrite_out <= 1'b0;
            MemtoReg_out <= 1'b0;
            Branch_out <= 1'b0;
            Uncondbranch_out <= 1'b0;
            Setflags_out <= 1'b0;
            BCond_out <= 1'b0;
            IsDiv_out <= 1'b0;
            DivSigned_out <= 1'b0;
            IsMul_out <= 1'b0;

            valid <= 1'b0;
        end
      else if (flush) begin
         valid <= 1'b0;

            // Turn this pipeline entry into a NOP
            ALUOp_out <= 4'd0;
            ALUSrc_out <= 1'b0;
            RegWrite_out <= 1'b0;
            MemRead_out <= 1'b0;
            MemWrite_out <= 1'b0;
            MemtoReg_out <= 1'b0;
            Branch_out <= 1'b0;
            Uncondbranch_out <= 1'b0;
            Setflags_out <= 1'b0;
            BCond_out <= 1'b0;
            IsDiv_out <= 1'b0;
            DivSigned_out <= 1'b0;
            IsMul_out <= 1'b0;
        end
        
        else if(!stall) begin
             PC_out <= PC_in;
            Instruction_out <= Instruction_in;
            ReadData1_out <= ReadData1_in;
            ReadData2_out <= ReadData2_in;
            Immediate_out <= Immediate_in;

            Rn_out <= Rn_in;
            Rm_out <= Rm_in;
            Rd_out <= Rd_in;

            ALUOp_out <= ALUOp_in;
            ALUSrc_out <= ALUSrc_in;
            RegWrite_out <= RegWrite_in;
            MemRead_out <= MemRead_in;
            MemWrite_out <= MemWrite_in;
            MemtoReg_out <= MemtoReg_in;
            Branch_out <= Branch_in;
            Uncondbranch_out <= Uncondbranch_in;
            Setflags_out <= Setflags_in;
            BCond_out <= BCond_in;
            IsDiv_out <= IsDiv_in;
            DivSigned_out <= DivSigned_in;
            IsMul_out <= IsMul_in;
            valid <= valid_in;
            end
            end
endmodule 

module EX_MEM(
    input Clk,
    input reset,
    input stall,
    input flush,
    input [63:0] ALUResult_in,
    input [63:0] WriteData_in,
    input [4:0] Rd_in,
    input [3:0] Flags_in,
    input MemRead_in,
    input MemWrite_in,
    input MemtoReg_in,
    input RegWrite_in,
    input Setflags_in,
    
    output reg [63:0] ALUResult_out,
    output reg [63:0] WriteData_out,
    output reg [4:0] Rd_out,
    output reg [3:0] Flags_out,
     output reg MemRead_out,
    output reg MemWrite_out,
    output reg MemtoReg_out,
    output reg RegWrite_out,
    output reg Setflags_out,
    output reg valid,
    input valid_in
    );
    
    always@(posedge Clk) begin
        if(reset) begin
             ALUResult_out <= 64'd0;
            WriteData_out <= 64'd0;
            Rd_out <= 5'd0;
            Flags_out <= 4'd0;

            MemRead_out <= 1'b0;
            MemWrite_out <= 1'b0;
            MemtoReg_out <= 1'b0;
            RegWrite_out <= 1'b0;
            Setflags_out <= 1'b0;

            valid <= 1'b0;
        end
        else if(flush) begin
            MemRead_out <= 1'b0;
            MemWrite_out <= 1'b0;
            MemtoReg_out <= 1'b0;
            RegWrite_out <= 1'b0;
            Setflags_out <= 1'b0;

            valid <= 1'b0;
        end
        
        else if(!stall) begin
            ALUResult_out <= ALUResult_in;
            WriteData_out <= WriteData_in;
            Rd_out <= Rd_in;
            Flags_out <= Flags_in;

            MemRead_out <= MemRead_in;
            MemWrite_out <= MemWrite_in;
            MemtoReg_out <= MemtoReg_in;
            RegWrite_out <= RegWrite_in;
            Setflags_out <= Setflags_in;

            valid <= valid_in;
         end  
         end 
         
endmodule

module MEM_WB (
    input Clk,
    input reset,
    input stall,
    input flush,
    input valid_in,
    input [63:0] ReadData_in,
    input [63:0] ALUResult_in,
    input [4:0] Rd_in,
     input MemtoReg_in,
    input RegWrite_in,
    output reg [63:0] ReadData_out,
    output reg [63:0] ALUResult_out,
    output reg [4:0] Rd_out,
     output reg MemtoReg_out,
    output reg RegWrite_out,
    output reg valid
    );
    always@(posedge Clk) begin
        if(reset) begin 
             ReadData_out <= 64'd0;
            ALUResult_out <= 64'd0;
            Rd_out <= 5'd0;

            MemtoReg_out <= 1'b0;
            RegWrite_out <= 1'b0;

            valid <= 1'b0;
        end
    else if(flush) begin 
          MemtoReg_out <= 1'b0;
            RegWrite_out <= 1'b0;

            valid <= 1'b0;
        end
    else if (!stall) begin
          ReadData_out <= ReadData_in;
            ALUResult_out <= ALUResult_in;
            Rd_out <= Rd_in;

            MemtoReg_out <= MemtoReg_in;
            RegWrite_out <= RegWrite_in;

            valid <= valid_in;
   end
   end
   endmodule