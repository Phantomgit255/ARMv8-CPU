`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 10:32:52 PM
// Design Name: 
// Module Name: core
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


module core(
    input Clk,
    input reset,
    input [31:0] instruction,
    input [63:0] DMemReadData,
    output [63:0] PC,
    output [63:0] DMemAddr,
    output [63:0] DMemWriteData,
    output DMemRead,
    output DMemWrite
);
    wire Reg2Loc, ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, Uncondbranch;
    wire [3:0] ALUOp;
    wire [2:0] SignOp;
    wire [63:0] BusA, BusB, SignExOut, ALU_Result, ALU_b, wb_data, Next_PC;
    wire Zero;
    wire Setflags, Neg, Carry, Overflow;
    wire BCond, cond_true;
    wire [3:0] Flags;
    wire [4:0] RA = instruction[9:5];
    wire [4:0] RB = Reg2Loc ? instruction[4:0] : instruction[20:16]; //mux
    wire [4:0] RW = instruction[4:0];
   wire IsDiv, DivSigned, div_busy, div_done;
   wire [63:0] div_q;
   wire stall = IsDiv & ~div_done;
    reg [63:0] PC_reg;
    assign PC = PC_reg;
    always @(posedge Clk)
        if (reset) PC_reg <= 64'd0;
        else if (!stall)      PC_reg <= Next_PC;
   
   div_unit u_div(
        .Clk(Clk), .reset(reset), .start(IsDiv),
        .dividend(BusA), .divisor(BusB), .is_signed(DivSigned),
        .busy(div_busy), .done(div_done), .quotient(div_q), .remainder()
    );
    control u_control(
        .Reg2Loc(Reg2Loc), .ALUSrc(ALUSrc), .MemtoReg(MemtoReg),
        .RegWrite(RegWrite), .MemRead(MemRead), .MemWrite(MemWrite),
        .Branch(Branch), .Uncondbranch(Uncondbranch),
        .ALUOp(ALUOp), .SignOp(SignOp), .opcode(instruction[31:21]), .Setflags(Setflags), .BCond(BCond), .funct(instruction[15:10]),
        .IsDiv(IsDiv), .DivSigned(DivSigned)
    );

    signext u_signext(
        .SignExOut(SignExOut), .Instruction(instruction[25:0]), .SignOp(SignOp)
    );

    regfile u_regfile(
        .BusA(BusA), .BusB(BusB), .BusW(wb_data),
        .RA(RA), .RB(RB), .RW(RW), .RegWr(RegWrite & ~stall), .Clk(Clk)
    );

    assign ALU_b = ALUSrc ? SignExOut : BusB; //mux

    alu u_alu(
        .BusW(ALU_Result), .BusA(BusA), .BusB(ALU_b),
        .ALUCtrl(ALUOp), .Zero(Zero), .Neg(Neg), .Carry(Carry), .Overflow(Overflow)
    );
    setflags u_setflags(.Clk(Clk), .Setflags(Setflags), .FlagsIn({Neg, Zero, Carry, Overflow}), .Flags(Flags));

    assign DMemAddr      = ALU_Result;
    assign DMemWriteData = BusB;
    assign DMemRead      = MemRead;
    assign DMemWrite     = MemWrite;
    assign wb_data       = IsDiv ? div_q : (MemtoReg ? DMemReadData : ALU_Result);

    NextPC u_nextpc(
        .NextPC(Next_PC), .CurrentPC(PC_reg), .SignExtImm64(SignExOut),
        .Branch(Branch), .ALUZero(Zero), .Uncondbranch(Uncondbranch|(BCond && cond_true))
    );
    
    condcheck u_condcheck(.cond(instruction[3:0]), .Flags(Flags), .cond_true(cond_true));
endmodule
