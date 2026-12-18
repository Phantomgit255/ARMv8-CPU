`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/12/2026 03:08:07 PM
// Design Name: 
// Module Name: core_pipeline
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


module core_pipeline #(
    parameter USE_CACHE = 0)(
    input Clk,
    input reset,
    input ICacheReady,
    input DCacheReady,
    input [31:0] instruction,
    output reg [63:0] PC,
    input [63:0] DMemReadData,
    output [63:0] DMemAddr,
    output [63:0] DMemWriteData,
    output DMemRead,
    output DMemWrite
    );
    wire pc_stall;
    wire ifid_stall;
    wire idex_stall;
    wire exmem_stall;
    wire memwb_stall;
    wire instruction_cache_stall;
    wire data_cache_stall;
    wire cache_stall;
    wire flush_ifid;
    wire flush_idex;
    wire [63:0] WB_ReadData;
    wire [63:0] WB_ALUResult;
    wire [4:0] WB_Rd;
    wire WB_MemtoReg;
    wire WB_RegWrite;
    wire WB_valid;
    wire load_use_stall;
    wire uses_Rn;
    wire uses_Rm;
    wire [63:0] PC_plus4;
    assign PC_plus4 = PC+64'd4;
//IF STAGE
  wire branch_taken;
  wire [63:0] branch_target;

   always @(posedge Clk) begin
    if (reset)
    PC <= 64'd0;
    else if (!pc_stall) begin
        if (branch_taken)
            PC <= branch_target;
        else
            PC <= PC_plus4;
    end
end
    // IF/ID outputs
    wire [63:0] IF_PC;
    wire [31:0] IF_Instruction;
    wire IF_valid;

   IF_ID u_IF_ID(
        .Clk(Clk),
        .reset(reset),
        .stall(ifid_stall),
        .flush(flush_ifid),
        .PC_in(PC),
        .Instruction_in(instruction),
        .PC_out(IF_PC),
        .Instruction_out(IF_Instruction),
        .valid(IF_valid)
    );
    
    //ID stage
    wire Reg2Loc_ID;
    wire ALUSrc_ID;
    wire MemtoReg_ID;
    wire RegWrite_ID;
    wire MemRead_ID;
    wire MemWrite_ID;
    wire Branch_ID;
    wire Uncondbranch_ID;
    wire Setflags_ID;
    wire BCond_ID;
    wire IsDiv_ID;
    wire DivSigned_ID;
    wire IsMul_ID;
    wire [3:0] ALUOp_ID;
    wire [2:0] SignOp_ID;
    wire [63:0] ReadData1_ID;
    wire [63:0] ReadData2_ID;
    wire [63:0] Immediate_ID;
    wire [4:0] Rn_ID;
    wire [4:0] Rm_ID;
    wire [4:0] Rd_ID;
    assign Rn_ID = IF_Instruction[9:5];

    assign Rm_ID = Reg2Loc_ID ?
                   IF_Instruction[4:0] :
                   IF_Instruction[20:16];

    assign Rd_ID = IF_Instruction[4:0];
    wire [63:0] wb_data;
    wire [4:0] wb_rd;
    wire wb_regwrite;
    control u_control(
        .Reg2Loc(Reg2Loc_ID),
        .ALUSrc(ALUSrc_ID),
        .MemtoReg(MemtoReg_ID),
        .RegWrite(RegWrite_ID),
        .MemRead(MemRead_ID),
        .MemWrite(MemWrite_ID),
        .Branch(Branch_ID),
        .Uncondbranch(Uncondbranch_ID),
        .ALUOp(ALUOp_ID),
        .SignOp(SignOp_ID),
        .Setflags(Setflags_ID),
        .BCond(BCond_ID),
        .IsDiv(IsDiv_ID),
        .DivSigned(DivSigned_ID),
        .opcode(IF_Instruction[31:21]),
        .funct(IF_Instruction[15:10]),
        .IsMul(IsMul_ID)
    );
     regfile u_regfile(
        .BusA(ReadData1_ID),
        .BusB(ReadData2_ID),
        .BusW(wb_data),
        .RA(Rn_ID),
        .RB(Rm_ID),
        .RW(wb_rd),
        .RegWr(wb_regwrite),
        .Clk(Clk)
    );
    wire [63:0] ID_ForwardedReadData1;
    wire [63:0] ID_ForwardedReadData2;
    assign ID_ForwardedReadData1 = (wb_regwrite && wb_rd!=5'd31 && wb_rd == Rn_ID) ? wb_data:ReadData1_ID;
    assign ID_ForwardedReadData2 = (wb_regwrite && wb_rd!=5'd31 && wb_rd == Rm_ID) ? wb_data:ReadData2_ID;
     signext u_signext(
        .SignExOut(Immediate_ID),
        .Instruction(IF_Instruction[25:0]),
        .SignOp(SignOp_ID)
    );
    
    wire [63:0] ID_PC;
    wire [31:0] ID_Instruction;
    wire [63:0] ID_ReadData1;
    wire [63:0] ID_ReadData2;
    wire [63:0] ID_Immediate;
    wire [4:0] ID_Rn;
    wire [4:0] ID_Rm;
    wire [4:0] ID_Rd;
    wire [3:0] ID_ALUOp;
    wire ID_ALUSrc;
    wire ID_RegWrite;
    wire ID_MemRead;
    wire ID_MemWrite;
    wire ID_MemtoReg;
    wire ID_Branch;
    wire ID_Uncondbranch;
    wire ID_Setflags;
    wire ID_BCond;
    wire ID_IsDiv;
    wire ID_DivSigned;
    wire ID_IsMul;
    wire ID_valid;
     ID_EX u_ID_EX(
        .Clk(Clk),
        .reset(reset),
        .stall(idex_stall),
        .flush(flush_idex),
        .PC_in(IF_PC),
        .Instruction_in(IF_Instruction),
        .ReadData1_in(ID_ForwardedReadData1),
        .ReadData2_in(ID_ForwardedReadData2),
        .Immediate_in(Immediate_ID),
        .Rn_in(Rn_ID),
        .Rm_in(Rm_ID),
        .Rd_in(Rd_ID),
        .ALUOp_in(ALUOp_ID),
        .ALUSrc_in(ALUSrc_ID),
        .RegWrite_in(RegWrite_ID),
        .MemRead_in(MemRead_ID),
        .MemWrite_in(MemWrite_ID),
        .MemtoReg_in(MemtoReg_ID),
        .Branch_in(Branch_ID),
        .Uncondbranch_in(Uncondbranch_ID),
        .Setflags_in(Setflags_ID),
        .BCond_in(BCond_ID),
        .IsDiv_in(IsDiv_ID),
        .DivSigned_in(DivSigned_ID),
        .valid_in(IF_valid),
        .PC_out(ID_PC),
        .Instruction_out(ID_Instruction),
        .ReadData1_out(ID_ReadData1),
        .ReadData2_out(ID_ReadData2),
        .Immediate_out(ID_Immediate),
        .Rn_out(ID_Rn),
        .Rm_out(ID_Rm),
        .Rd_out(ID_Rd),
        .ALUOp_out(ID_ALUOp),
        .ALUSrc_out(ID_ALUSrc),
        .RegWrite_out(ID_RegWrite),
        .MemRead_out(ID_MemRead),
        .MemWrite_out(ID_MemWrite),
        .MemtoReg_out(ID_MemtoReg),
        .Branch_out(ID_Branch),
        .Uncondbranch_out(ID_Uncondbranch),
        .Setflags_out(ID_Setflags),
        .BCond_out(ID_BCond),
        .IsDiv_out(ID_IsDiv),
        .DivSigned_out(ID_DivSigned),
        .valid(ID_valid),
        .IsMul_in(IsMul_ID),
        .IsMul_out(ID_IsMul)
    );
    
    //EX stage
     // Forwarding signals
    reg [1:0] ForwardA;
    reg [1:0] ForwardB;
    reg [63:0] ForwardDataA;
    reg [63:0] ForwardDataB;
    wire [63:0] EX_ALU_B;
    // EX/MEM outputs
    wire [63:0] EX_ALUResult;
    wire [63:0] EX_WriteData;
    wire [4:0] EX_Rd;
    wire [3:0] EX_Flags;
    wire EX_MemRead;
    wire EX_MemWrite;
    wire EX_MemtoReg;
    wire EX_RegWrite;
    wire EX_Setflags;
    wire EX_valid;
     // ALU outputs
    wire [63:0] ALU_Result;
    wire ALU_Zero;
    wire ALU_Neg;
    wire ALU_Carry;
    wire ALU_Overflow;
    // Processor flags
    wire [3:0] CurrentFlags;
    wire cond_true;
    
    wire div_start;
    wire div_busy;
    wire div_done;
    wire [63:0] div_quotient;
    wire [63:0] div_remainder;
    wire div_stall;
    reg div_started;
    wire mul_start;
    wire mul_busy;
    wire mul_done;
    wire [63:0] mul_result;
    wire mul_stall;
    reg mul_started;
    //forwarding unit
    
    always@(*) begin
        ForwardA = 2'b00;
        ForwardB = 2'b00;
        //Forward from EX/MEM
        if(EX_valid && EX_RegWrite && !EX_MemtoReg && EX_Rd != 5'd31 && EX_Rd == ID_Rn)
            ForwardA = 2'b10;
        if(EX_valid && EX_RegWrite && !EX_MemtoReg && EX_Rd != 5'd31 && EX_Rd == ID_Rm)
            ForwardB = 2'b10;
        //Forward from MEM/WB
        if(wb_regwrite && wb_rd!=5'd31 && wb_rd == ID_Rn && ForwardA == 2'b00)
            ForwardA = 2'b01;
        if(wb_regwrite && wb_rd!=5'd31 && wb_rd == ID_Rm && ForwardB == 2'b00)
            ForwardB = 2'b01;
       end
         always @(*) begin
            case(ForwardA)
                2'b10: ForwardDataA = EX_ALUResult;
                2'b01: ForwardDataA = wb_data;
                default: ForwardDataA = ID_ReadData1;
                endcase
               end
           always @(*) begin
            case(ForwardB)
                2'b10: ForwardDataB = EX_ALUResult;
                2'b01: ForwardDataB = wb_data;
                default: ForwardDataB = ID_ReadData2;
                endcase
               end
         assign EX_ALU_B = ID_ALUSrc ? ID_Immediate:ForwardDataB;
         //div integration
    assign div_start = ID_valid && ID_IsDiv && !div_started && !div_done;
   assign mul_start = ID_valid && ID_IsMul && !mul_started && !mul_done;
    always @(posedge Clk) begin
    if (reset)
        mul_started <= 1'b0;
    else if (mul_start)
        mul_started <= 1'b1;
    else if (mul_done)
        mul_started <= 1'b0;
end
    always @(posedge Clk) begin
    if (reset)
        div_started <= 1'b0;
    else if (div_start)
        div_started <= 1'b1;
    else if (div_done)
        div_started <= 1'b0;
end
         alu u_alu(
        .BusW(ALU_Result),
        .BusA(ForwardDataA),
        .BusB(EX_ALU_B),
        .ALUCtrl(ID_ALUOp),
        .Zero(ALU_Zero),
        .Neg(ALU_Neg),
        .Carry(ALU_Carry),
        .Overflow(ALU_Overflow)
    );
    
    div_unit u_div_unit(
    .Clk(Clk),
    .reset(reset),
    .start(div_start),
    .dividend(ForwardDataA),
    .divisor(ForwardDataB),
    .is_signed(ID_DivSigned),
    .busy(div_busy),
    .done(div_done),
    .quotient(div_quotient),
    .remainder(div_remainder)
);

    mul_unit u_mul_unit(
    .Clk(Clk),
    .reset(reset),
    .start(mul_start),
    .operand_a(ForwardDataA),
    .operand_b(ForwardDataB),
    .busy(mul_busy),
    .done(mul_done),
    .result(mul_result)
);
    condcheck u_condcheck(
        .cond(ID_Instruction[3:0]),
        .Flags(CurrentFlags),
        .cond_true(cond_true)
    );
    
 setflags u_setflags(
        .Clk(Clk),
        .Setflags(ID_Setflags && ID_valid && !div_stall && !mul_stall),
        .FlagsIn({ALU_Neg, ALU_Zero,
                  ALU_Carry, ALU_Overflow}),
        .Flags(CurrentFlags)
    );
    
    //Branch Decision
    wire cbz_zero = (ForwardDataB == 64'd0);
    assign branch_taken = ID_valid && !data_cache_stall && !div_stall && !mul_stall && (ID_Uncondbranch || (ID_Branch && cbz_zero) || (ID_BCond && cond_true));
    assign branch_target = ID_PC + ID_Immediate;
    assign flush_ifid = branch_taken || (instruction_cache_stall && !data_cache_stall && !load_use_stall && !div_stall && !mul_stall);
    assign flush_idex = !data_cache_stall && !div_stall && !mul_stall && (branch_taken || load_use_stall);
      EX_MEM u_EX_MEM(
        .Clk(Clk),
        .reset(reset),
        .stall(exmem_stall),
        .flush(1'b0),
        .ALUResult_in(ID_IsDiv ? div_quotient :ID_IsMul ? mul_result: ALU_Result),
        .WriteData_in(ForwardDataB),
        .Rd_in(ID_Rd),
        .Flags_in({ALU_Neg, ALU_Zero,  ALU_Carry, ALU_Overflow}),
        .MemRead_in(ID_MemRead && ID_valid && !div_stall &&!mul_stall),
        .MemWrite_in(ID_MemWrite && ID_valid && !div_stall && !mul_stall),
        .MemtoReg_in(ID_MemtoReg && ID_valid && !div_stall && !mul_stall),
        .RegWrite_in(ID_RegWrite && ID_valid && !div_stall && !mul_stall),
        .Setflags_in(ID_Setflags && ID_valid && !div_stall && !mul_stall),
        .valid_in(ID_valid && !div_stall && !mul_stall),
        .ALUResult_out(EX_ALUResult),
        .WriteData_out(EX_WriteData),
        .Rd_out(EX_Rd),
        .Flags_out(EX_Flags),
        .MemRead_out(EX_MemRead),
        .MemWrite_out(EX_MemWrite),
        .MemtoReg_out(EX_MemtoReg),
        .RegWrite_out(EX_RegWrite),
        .Setflags_out(EX_Setflags),
        .valid(EX_valid)
    );
    
  //MEM Stage
  
  assign DMemAddr = EX_ALUResult;
  assign DMemWriteData = EX_WriteData;
  assign DMemRead = EX_valid && EX_MemRead;
  assign DMemWrite = EX_valid && EX_MemWrite;
  
MEM_WB u_MEM_WB(
    .Clk(Clk),
    .reset(reset),
    .stall(memwb_stall),
    .flush(1'b0), .valid_in(EX_valid),
 .ReadData_in(DMemReadData),
    .ALUResult_in(EX_ALUResult),
    .Rd_in(EX_Rd),
    .MemtoReg_in(EX_MemtoReg && EX_valid),
    .RegWrite_in(EX_RegWrite && EX_valid),
       .ReadData_out(WB_ReadData),
    .ALUResult_out(WB_ALUResult),
    .Rd_out(WB_Rd),
    .MemtoReg_out(WB_MemtoReg),
    .RegWrite_out(WB_RegWrite),.valid(WB_valid));
    
    assign wb_data = WB_MemtoReg ? WB_ReadData:WB_ALUResult;
    assign wb_rd = WB_Rd;
    assign wb_regwrite = WB_valid && WB_RegWrite;
    
    
    //Hazard
    assign uses_Rn = !Uncondbranch_ID && !BCond_ID && !Branch_ID;
    assign uses_Rm = (!ALUSrc_ID || MemWrite_ID) && !Uncondbranch_ID && !BCond_ID;
    assign load_use_stall = IF_valid && ID_valid && ID_MemRead && (ID_Rd != 5'd31) && ((uses_Rn && ( ID_Rd == Rn_ID)) || (uses_Rm && (ID_Rd == Rm_ID)));
    assign instruction_cache_stall = USE_CACHE && !ICacheReady;
    assign data_cache_stall = USE_CACHE && EX_valid && (EX_MemRead || EX_MemWrite) && !DCacheReady;
    assign cache_stall = instruction_cache_stall || data_cache_stall;
    assign pc_stall = data_cache_stall || ((instruction_cache_stall || load_use_stall || div_stall || mul_stall) && !branch_taken);
    assign ifid_stall = data_cache_stall|| ((load_use_stall || div_stall || mul_stall) && !branch_taken);
    assign idex_stall = data_cache_stall || div_stall || mul_stall;
    assign exmem_stall = data_cache_stall;
    assign memwb_stall = data_cache_stall;
    assign div_stall = ID_valid && ID_IsDiv && !div_done;
    assign mul_stall = ID_valid && ID_IsMul && !mul_done;
    
    
    reg[63:0] cycle_count;
    reg[63:0] retired_count;
    always@(posedge Clk) begin
        if(reset) begin 
            cycle_count<=64'd0;
            retired_count<=64'd0;
         end
        else begin 
            cycle_count<=cycle_count + 64'd1;
            if(WB_valid && !memwb_stall)
                retired_count <= retired_count + 64'd1;
            end
         end
endmodule

