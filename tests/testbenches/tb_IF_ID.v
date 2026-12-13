`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/12/2026 02:48:56 PM
// Design Name: 
// Module Name: tb_IF_ID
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


`timescale 1ns / 1ps
module tb_pipeline_regs;

reg Clk;
reg reset, stall, flush;
integer errors = 0;

always #5 Clk = ~Clk;

task check64(input [255:0] name, input [63:0] got, input [63:0] exp);
    begin
        if (got !== exp) begin
            $display("FAIL [%s] got=%h exp=%h at time %0t", name, got, exp, $time);
            errors = errors + 1;
        end else begin
            $display("PASS [%s] got=%h at time %0t", name, got, $time);
        end
    end
endtask

task check32(input [255:0] name, input [31:0] got, input [31:0] exp);
    begin
        if (got !== exp) begin
            $display("FAIL [%s] got=%h exp=%h at time %0t", name, got, exp, $time);
            errors = errors + 1;
        end else begin
            $display("PASS [%s] got=%h at time %0t", name, got, $time);
        end
    end
endtask

task check1(input [255:0] name, input got, input exp);
    begin
        if (got !== exp) begin
            $display("FAIL [%s] got=%b exp=%b at time %0t", name, got, exp, $time);
            errors = errors + 1;
        end else begin
            $display("PASS [%s] got=%b at time %0t", name, got, $time);
        end
    end
endtask

// ================= IF_ID =================
reg  [63:0] ifid_PC_in;
reg  [31:0] ifid_Instr_in;
wire [63:0] ifid_PC_out;
wire [31:0] ifid_Instr_out;
wire        ifid_valid;

IF_ID u_ifid(
    .Clk(Clk), .reset(reset), .stall(stall), .flush(flush),
    .PC_in(ifid_PC_in), .Instruction_in(ifid_Instr_in),
    .PC_out(ifid_PC_out), .Instruction_out(ifid_Instr_out),
    .valid(ifid_valid)
);

// ================= ID_EX =================
reg  [63:0] idex_PC_in;
reg  [31:0] idex_Instr_in;
reg  [63:0] idex_RD1_in, idex_RD2_in, idex_Imm_in;
reg  [4:0]  idex_Rn_in, idex_Rm_in, idex_Rd_in;
reg  [3:0]  idex_ALUOp_in;
reg         idex_ALUSrc_in, idex_RegWrite_in, idex_MemRead_in, idex_MemWrite_in,
            idex_MemtoReg_in, idex_Branch_in, idex_Uncond_in, idex_Setflags_in,
            idex_BCond_in, idex_IsDiv_in, idex_DivSigned_in, idex_valid_in;

wire [63:0] idex_PC_out;
wire [31:0] idex_Instr_out;
wire [63:0] idex_RD1_out, idex_RD2_out, idex_Imm_out;
wire [4:0]  idex_Rn_out, idex_Rm_out, idex_Rd_out;
wire [3:0]  idex_ALUOp_out;
wire        idex_ALUSrc_out, idex_RegWrite_out, idex_MemRead_out, idex_MemWrite_out,
            idex_MemtoReg_out, idex_Branch_out, idex_Uncond_out, idex_Setflags_out,
            idex_BCond_out, idex_IsDiv_out, idex_DivSigned_out, idex_valid;

ID_EX u_idex(
    .Clk(Clk), .reset(reset), .stall(stall), .flush(flush),
    .PC_in(idex_PC_in), .Instruction_in(idex_Instr_in),
    .ReadData1_in(idex_RD1_in), .ReadData2_in(idex_RD2_in), .Immediate_in(idex_Imm_in),
    .Rn_in(idex_Rn_in), .Rm_in(idex_Rm_in), .Rd_in(idex_Rd_in),
    .ALUOp_in(idex_ALUOp_in), .ALUSrc_in(idex_ALUSrc_in), .RegWrite_in(idex_RegWrite_in),
    .MemRead_in(idex_MemRead_in), .MemWrite_in(idex_MemWrite_in), .MemtoReg_in(idex_MemtoReg_in),
    .Branch_in(idex_Branch_in), .Uncondbranch_in(idex_Uncond_in), .Setflags_in(idex_Setflags_in),
    .BCond_in(idex_BCond_in), .IsDiv_in(idex_IsDiv_in), .DivSigned_in(idex_DivSigned_in),

    .PC_out(idex_PC_out), .Instruction_out(idex_Instr_out),
    .ReadData1_out(idex_RD1_out), .ReadData2_out(idex_RD2_out), .Immediate_out(idex_Imm_out),
    .Rn_out(idex_Rn_out), .Rm_out(idex_Rm_out), .Rd_out(idex_Rd_out),
    .ALUOp_out(idex_ALUOp_out), .ALUSrc_out(idex_ALUSrc_out), .RegWrite_out(idex_RegWrite_out),
    .MemRead_out(idex_MemRead_out), .MemWrite_out(idex_MemWrite_out), .MemtoReg_out(idex_MemtoReg_out),
    .Branch_out(idex_Branch_out), .Uncondbranch_out(idex_Uncond_out), .Setflags_out(idex_Setflags_out),
    .BCond_out(idex_BCond_out), .IsDiv_out(idex_IsDiv_out), .DivSigned_out(idex_DivSigned_out),
    .valid(idex_valid), .valid_in(idex_valid_in)
);

// ================= EX_MEM =================
reg  [63:0] exmem_ALU_in, exmem_WD_in;
reg  [4:0]  exmem_Rd_in;
reg  [3:0]  exmem_Flags_in;
reg         exmem_MemRead_in, exmem_MemWrite_in, exmem_MemtoReg_in,
            exmem_RegWrite_in, exmem_Setflags_in, exmem_valid_in;

wire [63:0] exmem_ALU_out, exmem_WD_out;
wire [4:0]  exmem_Rd_out;
wire [3:0]  exmem_Flags_out;
wire        exmem_MemRead_out, exmem_MemWrite_out, exmem_MemtoReg_out,
            exmem_RegWrite_out, exmem_Setflags_out, exmem_valid;

EX_MEM u_exmem(
    .Clk(Clk), .reset(reset), .stall(stall), .flush(flush),
    .ALUResult_in(exmem_ALU_in), .WriteData_in(exmem_WD_in), .Rd_in(exmem_Rd_in),
    .Flags_in(exmem_Flags_in),
    .MemRead_in(exmem_MemRead_in), .MemWrite_in(exmem_MemWrite_in),
    .MemtoReg_in(exmem_MemtoReg_in), .RegWrite_in(exmem_RegWrite_in),
    .Setflags_in(exmem_Setflags_in),
    .valid_in(exmem_valid_in),

    .ALUResult_out(exmem_ALU_out), .WriteData_out(exmem_WD_out), .Rd_out(exmem_Rd_out),
    .Flags_out(exmem_Flags_out),
    .MemRead_out(exmem_MemRead_out), .MemWrite_out(exmem_MemWrite_out),
    .MemtoReg_out(exmem_MemtoReg_out), .RegWrite_out(exmem_RegWrite_out),
    .Setflags_out(exmem_Setflags_out),
    .valid(exmem_valid)
);

// ================= MEM_WB =================
reg  [63:0] memwb_RD_in, memwb_ALU_in;
reg  [4:0]  memwb_Rd_in;
reg         memwb_MemtoReg_in, memwb_RegWrite_in, memwb_valid_in;

wire [63:0] memwb_RD_out, memwb_ALU_out;
wire [4:0]  memwb_Rd_out;
wire        memwb_MemtoReg_out, memwb_RegWrite_out, memwb_valid;

MEM_WB u_memwb(
    .Clk(Clk), .reset(reset), .stall(stall), .flush(flush),
    .valid_in(memwb_valid_in),
    .ReadData_in(memwb_RD_in), .ALUResult_in(memwb_ALU_in), .Rd_in(memwb_Rd_in),
    .MemtoReg_in(memwb_MemtoReg_in), .RegWrite_in(memwb_RegWrite_in),

    .ReadData_out(memwb_RD_out), .ALUResult_out(memwb_ALU_out), .Rd_out(memwb_Rd_out),
    .MemtoReg_out(memwb_MemtoReg_out), .RegWrite_out(memwb_RegWrite_out),
    .valid(memwb_valid)
);

// ================= Test sequence =================
initial begin
    Clk = 0; reset = 1; stall = 0; flush = 0;

    ifid_PC_in = 0; ifid_Instr_in = 0;
    idex_PC_in = 0; idex_Instr_in = 0;
    idex_RD1_in = 0; idex_RD2_in = 0; idex_Imm_in = 0;
    idex_Rn_in = 0; idex_Rm_in = 0; idex_Rd_in = 0;
    idex_ALUOp_in = 0; idex_ALUSrc_in = 0; idex_RegWrite_in = 0;
    idex_MemRead_in = 0; idex_MemWrite_in = 0; idex_MemtoReg_in = 0;
    idex_Branch_in = 0; idex_Uncond_in = 0; idex_Setflags_in = 0;
    idex_BCond_in = 0; idex_IsDiv_in = 0; idex_DivSigned_in = 0;

    exmem_ALU_in = 0; exmem_WD_in = 0; exmem_Rd_in = 0; exmem_Flags_in = 0;
    exmem_MemRead_in = 0; exmem_MemWrite_in = 0; exmem_MemtoReg_in = 0;
    exmem_RegWrite_in = 0; exmem_Setflags_in = 0; exmem_valid_in = 0;

    memwb_RD_in = 0; memwb_ALU_in = 0; memwb_Rd_in = 0;
    memwb_MemtoReg_in = 0; memwb_RegWrite_in = 0; memwb_valid_in = 0; idex_valid_in = 1'b1;

    @(posedge Clk); #1;
    // ---- 1) Check reset values ----
    check64("IF_ID reset PC",       ifid_PC_out,    64'd0);
    check32("IF_ID reset Instr",    ifid_Instr_out, 32'd0);
    check1 ("IF_ID reset valid",    ifid_valid,     1'b0);

    check1 ("ID_EX reset RegWrite", idex_RegWrite_out, 1'b0);
    check1 ("ID_EX reset valid",    idex_valid,         1'b0);
    check64("ID_EX reset PC",       idex_PC_out,        64'd0);

  check1 ("EX_MEM reset MemWrite", exmem_MemWrite_out, 1'b0);
    check1 ("EX_MEM reset RegWrite", exmem_RegWrite_out, 1'b0);
    check1 ("EX_MEM reset valid",    exmem_valid,        1'b0);
    check64("EX_MEM reset ALU",      exmem_ALU_out,      64'd0);

    check1 ("MEM_WB reset RegWrite", memwb_RegWrite_out, 1'b0);
    check1 ("MEM_WB reset valid",    memwb_valid,        1'b0);
    check64("MEM_WB reset ALU",      memwb_ALU_out,      64'd0);


    // ---- 2) Normal capture test ----
    @(negedge Clk);
    reset = 0;

    ifid_PC_in = 64'd4;
    ifid_Instr_in = 32'h8B000000;

    idex_PC_in = 64'd8;
    idex_Instr_in = 32'hCB000000;
    idex_RD1_in = 64'd100;
    idex_RD2_in = 64'd200;
    idex_Imm_in = 64'd50;
    idex_Rn_in = 5'd1;
    idex_Rm_in = 5'd2;
    idex_Rd_in = 5'd3;
    idex_ALUOp_in = 4'd5;
    idex_ALUSrc_in = 1'b1;
    idex_RegWrite_in = 1'b1;
    idex_MemRead_in = 1'b0;
    idex_MemWrite_in = 1'b0;
    idex_MemtoReg_in = 1'b0;
    idex_Branch_in = 1'b0;
    idex_Uncond_in = 1'b0;
    idex_Setflags_in = 1'b1;
    idex_BCond_in = 1'b0;
    idex_IsDiv_in = 1'b0;
    idex_DivSigned_in = 1'b0;

    exmem_ALU_in = 64'd300;
    exmem_WD_in = 64'd400;
    exmem_Rd_in = 5'd4;
    exmem_Flags_in = 4'b1010;
    exmem_MemRead_in = 1'b0;
    exmem_MemWrite_in = 1'b1;
    exmem_MemtoReg_in = 1'b0;
    exmem_RegWrite_in = 1'b0;
    exmem_Setflags_in = 1'b0;
    exmem_valid_in = 1'b1;

    memwb_RD_in = 64'd500;
    memwb_ALU_in = 64'd600;
    memwb_Rd_in = 5'd5;
    memwb_MemtoReg_in = 1'b1;
    memwb_RegWrite_in = 1'b1;
    memwb_valid_in = 1'b1;

    @(posedge Clk); #1;

    check64("IF_ID capture PC", ifid_PC_out, 64'd4);
    check32("IF_ID capture Instr", ifid_Instr_out, 32'h8B000000);
    check1("IF_ID capture valid", ifid_valid, 1'b1);

    check64("ID_EX capture PC", idex_PC_out, 64'd8);
    check64("ID_EX capture RD1", idex_RD1_out, 64'd100);
    check64("ID_EX capture RD2", idex_RD2_out, 64'd200);
    check64("ID_EX capture Imm", idex_Imm_out, 64'd50);
    check1("ID_EX capture RegWrite", idex_RegWrite_out, 1'b1);
    check1("ID_EX capture valid", idex_valid, 1'b1);

    check64("EX_MEM capture ALU", exmem_ALU_out, 64'd300);
    check64("EX_MEM capture WriteData", exmem_WD_out, 64'd400);
    check1("EX_MEM capture MemWrite", exmem_MemWrite_out, 1'b1);
    check1("EX_MEM capture valid", exmem_valid, 1'b1);

    check64("MEM_WB capture ReadData", memwb_RD_out, 64'd500);
    check64("MEM_WB capture ALU", memwb_ALU_out, 64'd600);
    check1("MEM_WB capture RegWrite", memwb_RegWrite_out, 1'b1);
    check1("MEM_WB capture valid", memwb_valid, 1'b1);


    // ---- 3) Stall test ----
    @(negedge Clk);
    stall = 1;

    // Change inputs. Outputs should NOT change during stall.
    ifid_PC_in = 64'd40;
    ifid_Instr_in = 32'hAAAAAAAA;

    idex_PC_in = 64'd80;
    idex_RD1_in = 64'd1000;
    idex_RD2_in = 64'd2000;

    exmem_ALU_in = 64'd3000;
    exmem_WD_in = 64'd4000;

    memwb_RD_in = 64'd5000;
    memwb_ALU_in = 64'd6000;

    @(posedge Clk); #1;

    check64("IF_ID stall PC", ifid_PC_out, 64'd4);
    check32("IF_ID stall Instr", ifid_Instr_out, 32'h8B000000);

    check64("ID_EX stall PC", idex_PC_out, 64'd8);
    check64("ID_EX stall RD1", idex_RD1_out, 64'd100);
    check64("ID_EX stall RD2", idex_RD2_out, 64'd200);

    check64("EX_MEM stall ALU", exmem_ALU_out, 64'd300);
    check64("EX_MEM stall WriteData", exmem_WD_out, 64'd400);

    check64("MEM_WB stall ReadData", memwb_RD_out, 64'd500);
    check64("MEM_WB stall ALU", memwb_ALU_out, 64'd600);


    // ---- 4) Release stall and capture new values ----
    @(negedge Clk);
    stall = 0;

    @(posedge Clk); #1;

    check64("IF_ID release stall PC", ifid_PC_out, 64'd40);
    check32("IF_ID release stall Instr", ifid_Instr_out, 32'hAAAAAAAA);

    check64("ID_EX release stall PC", idex_PC_out, 64'd80);
    check64("ID_EX release stall RD1", idex_RD1_out, 64'd1000);

    check64("EX_MEM release stall ALU", exmem_ALU_out, 64'd3000);
    check64("EX_MEM release stall WD", exmem_WD_out, 64'd4000);

    check64("MEM_WB release stall RD", memwb_RD_out, 64'd5000);
    check64("MEM_WB release stall ALU", memwb_ALU_out, 64'd6000);
    
    // ---- 5) Valid propagation test ----
@(negedge Clk);

idex_valid_in = 1'b0;
exmem_valid_in = 1'b0;
memwb_valid_in = 1'b0;

@(posedge Clk); #1;

check1("ID_EX invalid propagation", idex_valid, 1'b0);
check1("EX_MEM invalid propagation", exmem_valid, 1'b0);
check1("MEM_WB invalid propagation", memwb_valid, 1'b0);


    // ---- 6) Flush test ----
    @(negedge Clk);
    flush = 1;

    @(posedge Clk); #1;

    check1("IF_ID flush valid", ifid_valid, 1'b0);

    check1("ID_EX flush valid", idex_valid, 1'b0);
    check1("ID_EX flush RegWrite", idex_RegWrite_out, 1'b0);
    check1("ID_EX flush MemRead", idex_MemRead_out, 1'b0);
    check1("ID_EX flush MemWrite", idex_MemWrite_out, 1'b0);

    check1("EX_MEM flush valid", exmem_valid, 1'b0);
    check1("EX_MEM flush MemRead", exmem_MemRead_out, 1'b0);
    check1("EX_MEM flush MemWrite", exmem_MemWrite_out, 1'b0);
    check1("EX_MEM flush RegWrite", exmem_RegWrite_out, 1'b0);

    check1("MEM_WB flush valid", memwb_valid, 1'b0);
    check1("MEM_WB flush RegWrite", memwb_RegWrite_out, 1'b0);


    // ---- 7) Release flush ----
    @(negedge Clk);
    flush = 0;
    idex_valid_in = 1'b1;
exmem_valid_in = 1'b1;
memwb_valid_in = 1'b1;

    @(posedge Clk); #1;

    check1("IF_ID after flush", ifid_valid, 1'b1);
    check1("ID_EX after flush", idex_valid, 1'b1);
    check1("EX_MEM after flush", exmem_valid, 1'b1);
    check1("MEM_WB after flush", memwb_valid, 1'b1);


    // ---- Final result ----
    $display("------------------------------------");

    if (errors == 0)
        $display("ALL TESTS PASSED");
    else
        $display("TESTS FAILED: %0d errors", errors);

    $display("------------------------------------");

    $finish;

end

endmodule