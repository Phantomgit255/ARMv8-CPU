`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/12/2026 04:59:49 PM
// Design Name: 
// Module Name: tb_top_pipeline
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

module tb_top_pipeline;

    reg Clk;
    reg reset;

    wire [7:0] debug_pc;
    wire debug_sig;

    top_pipeline uut (
        .Clk(Clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_sig(debug_sig)
    );

    // 10 ns clock period
    always #10 Clk = ~Clk;

    initial begin
        Clk = 1'b0;
        reset = 1'b1;

        // Hold reset for two clock cycles
        #20;
        reset = 1'b0;

        // Allow the program to execute
        #140000;
                $display("\n========== REGISTER VALUES ==========");

        $display("X1  = %h", uut.u_core_pipeline.u_regfile.registers[1]);
        $display("X2  = %h", uut.u_core_pipeline.u_regfile.registers[2]);
        $display("X3  = %h", uut.u_core_pipeline.u_regfile.registers[3]);
        $display("X4  = %h", uut.u_core_pipeline.u_regfile.registers[4]);
        $display("X5  = %h", uut.u_core_pipeline.u_regfile.registers[5]);
        $display("X6  = %h", uut.u_core_pipeline.u_regfile.registers[6]);
        $display("X7  = %h", uut.u_core_pipeline.u_regfile.registers[7]);
        $display("X8  = %h", uut.u_core_pipeline.u_regfile.registers[8]);
        $display("X9  = %h", uut.u_core_pipeline.u_regfile.registers[9]);
        $display("X10 = %h", uut.u_core_pipeline.u_regfile.registers[10]);
        $display("X11 = %h", uut.u_core_pipeline.u_regfile.registers[11]);
        $display("X12 = %h", uut.u_core_pipeline.u_regfile.registers[12]);
        $display("X13 = %h", uut.u_core_pipeline.u_regfile.registers[13]);
        $display("X14 = %h", uut.u_core_pipeline.u_regfile.registers[14]);
        $display("X15 = %h", uut.u_core_pipeline.u_regfile.registers[15]);
        $display("X16 = %h", uut.u_core_pipeline.u_regfile.registers[16]);
        $display("X17 = %h", uut.u_core_pipeline.u_regfile.registers[17]);

        $display("====================================\n");
        $display("\n========== DATA MEMORY VALUES ==========");

        $display("MEM[0] = %h", uut.u_dmem.mem[0]);
        $display("MEM[1] = %h", uut.u_dmem.mem[1]);
        $display("MEM[2] = %h", uut.u_dmem.mem[2]);
        $display("MEM[3] = %h", uut.u_dmem.mem[3]);
        $display("MEM[4] = %h", uut.u_dmem.mem[4]);
        $display("MEM[5] = %h", uut.u_dmem.mem[5]);
        $display("MEM[6] = %h", uut.u_dmem.mem[6]);
        $display("MEM[7] = %h", uut.u_dmem.mem[7]);

        $display("========================================\n");
        $finish;
    end
        // Monitor pipeline activity
    always @(posedge Clk) begin
        if (!reset) begin
            $display(
                "Time=%0t | PC=%h | IF_valid=%b | ID_valid=%b | EX_valid=%b",
                $time,
                uut.u_core_pipeline.PC,
                uut.u_core_pipeline.IF_valid,
                uut.u_core_pipeline.ID_valid,
                uut.u_core_pipeline.EX_valid
            );
        end
    end
        // Monitor division operations
    always @(posedge Clk) begin
        if (!reset && uut.u_core_pipeline.div_start) begin
            $display(
                "DIV START | Time=%0t | Instruction=%h | Dividend=%h | Divisor=%h | Signed=%b",
                $time,
                uut.u_core_pipeline.ID_Instruction,
                uut.u_core_pipeline.ForwardDataA,
                uut.u_core_pipeline.ForwardDataB,
                uut.u_core_pipeline.ID_DivSigned
            );
        end

        if (!reset && uut.u_core_pipeline.div_done) begin
            $display(
                "DIV DONE  | Time=%0t | Instruction=%h | Quotient=%h | Remainder=%h",
                $time,
                uut.u_core_pipeline.ID_Instruction,
                uut.u_core_pipeline.div_quotient,
                uut.u_core_pipeline.div_remainder
            );
        end
    end
    always @(posedge Clk) begin
    if (!reset && uut.u_core_pipeline.ID_IsDiv) begin
        $display(
            "DIV READ | Instruction=%h | Rn=%d | Rm=%d | ReadData2=%h | ForwardDataB=%h | X2=%h",
            uut.u_core_pipeline.ID_Instruction,
            uut.u_core_pipeline.ID_Rn,
            uut.u_core_pipeline.ID_Rm,
            uut.u_core_pipeline.ID_ReadData2,
            uut.u_core_pipeline.ForwardDataB,
            uut.u_core_pipeline.u_regfile.registers[2]
        );
    end
end
always @(posedge Clk) begin
    if (!reset && uut.u_core_pipeline.IF_Instruction == 32'h9AC20864) begin
        $display(
    "ID CAPTURE | Time=%0t | Rm_ID=%d | ReadData2_ID=%h | ID_ReadData2=%h | X2=%h",
    $time,
    uut.u_core_pipeline.Rm_ID,
    uut.u_core_pipeline.ReadData2_ID,
    uut.u_core_pipeline.ID_ReadData2,
    uut.u_core_pipeline.u_regfile.registers[2]
);
    end
end
always @(posedge Clk) begin
    if (!reset && uut.u_core_pipeline.wb_regwrite &&
        uut.u_core_pipeline.wb_rd == 5'd2) begin

        $display(
            "X2 WRITE | Time=%0t | WB_Data=%h | WB_Rd=%d",
            $time,
            uut.u_core_pipeline.wb_data,
            uut.u_core_pipeline.wb_rd
        );
    end
end
always @(posedge Clk) begin
    if (!reset && uut.u_core_pipeline.div_start) begin
        $display(
            "DIV CHECK | Time=%0t | Instruction=%h | Dividend=%h | Divisor=%h | Signed=%b",
            $time,
            uut.u_core_pipeline.ID_Instruction,
            uut.u_core_pipeline.ForwardDataA,
            uut.u_core_pipeline.ForwardDataB,
            uut.u_core_pipeline.ID_DivSigned
        );
    end
end
always @(posedge Clk) begin
    if (!reset && uut.u_core_pipeline.div_done) begin
        $display(
            "DIV RESULT | Time=%0t | Instruction=%h | Quotient=%h | Remainder=%h",
            $time,
            uut.u_core_pipeline.ID_Instruction,
            uut.u_core_pipeline.div_quotient,
            uut.u_core_pipeline.div_remainder
        );
    end
end
always @(posedge Clk) begin
    if (!reset && uut.u_core_pipeline.ID_IsDiv) begin
        $display(
            "DIV CONTROL | Time=%0t | Instr=%h | Started=%b | Start=%b | Busy=%b | Done=%b | Stall=%b | ID_valid=%b",
            $time,
            uut.u_core_pipeline.ID_Instruction,
            uut.u_core_pipeline.div_started,
            uut.u_core_pipeline.div_start,
            uut.u_core_pipeline.div_busy,
            uut.u_core_pipeline.div_done,
            uut.u_core_pipeline.div_stall,
            uut.u_core_pipeline.ID_valid
        );
    end
end
endmodule