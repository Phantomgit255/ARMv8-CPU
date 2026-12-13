`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/13/2026 04:35:56 PM
// Design Name: 
// Module Name: tb_pipe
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

module tb_pipe;

    reg Clk = 0;
    reg reset = 1;

    wire [63:0] PC, DMemAddr, DMemWriteData, DMemReadData;
    wire [31:0] instruction;
    wire DMemRead, DMemWrite;

    core_pipeline dut(
        .Clk(Clk),
        .reset(reset),
        .instruction(instruction),
        .DMemReadData(DMemReadData),
        .PC(PC),
        .DMemAddr(DMemAddr),
        .DMemWriteData(DMemWriteData),
        .DMemRead(DMemRead),
        .DMemWrite(DMemWrite)
    );

    Imem #(
        .INIT_FILE("C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/program.hex")
    ) imem0(
        .PC(PC),
        .instruction(instruction)
    );

    dmem dmem0(
        .Clk(Clk),
        .Addr(DMemAddr),
        .WriteData(DMemWriteData),
        .MemRead(DMemRead),
        .MemWrite(DMemWrite),
        .ReadData(DMemReadData)
    );

    always #5 Clk = ~Clk;

    integer cycles = 0;
    integer errors = 0;
    integer k;

    task check(
        input [127:0] name,
        input [63:0] got,
        input [63:0] expected
    );
        begin
            if (got !== expected) begin
                errors = errors + 1;
                $display("FAIL %0s: got %0d, expected %0d",
                         name, $signed(got), $signed(expected));
            end
            else begin
                $display("PASS %0s = %0d", name, $signed(got));
            end
        end
    endtask

    // Count clock cycles
    always @(posedge Clk) begin
        if (!reset)
            cycles <= cycles + 1;
    end

    // Pipeline monitoring
    always @(posedge Clk) begin
        if (!reset) begin

            $display("cyc %0d  IF pc=%0d  ID=%h  EX=%h",
                     cycles, PC, dut.IF_Instruction, dut.ID_Instruction);

            if (dut.wb_regwrite && dut.wb_rd != 5'd31) begin
                $display("           WB: X%0d <= %0d",
                         dut.wb_rd, $signed(dut.wb_data));
            end

            if (DMemWrite) begin
                $display("           MEM: [%0d] <= %0d",
                         DMemAddr, $signed(DMemWriteData));
            end

            if (dut.branch_taken) begin
                $display("           BRANCH TAKEN: target = %0d",
                         dut.branch_target);
            end

        end
    end

    // Simulation timeout
    initial begin
        #20000;
        $display("TIMEOUT: halt (B .) never reached the decode stage");
        $finish;
    end

    // Main test
    initial begin

        repeat (2) @(posedge Clk);
        #1 reset = 0;

        wait (dut.IF_valid && dut.IF_Instruction === 32'h14000000);

        repeat (6) @(posedge Clk);
        #1;

        $display("----------------------------------------");
        $display("Halt reached decode at cycle ~%0d", cycles - 6);

        // Register checks
   check("X1", dut.u_regfile.registers[1], 64'd100);
check("X2", dut.u_regfile.registers[2], 64'd7);
check("X3", dut.u_regfile.registers[3], 64'd14);
check("X4", dut.u_regfile.registers[4], 64'd114);
check("X5", dut.u_regfile.registers[5], 64'd14);
check("X6", dut.u_regfile.registers[6], 64'd114);
check("flags",
      {60'd0, dut.u_setflags.Flags},
      64'd8);

        // Flags: expected {N,Z,C,V} = 4'b1000
        check("flags",
              {60'd0, dut.u_setflags.Flags},
              64'd8);

        // Check unused registers
        for (k = 5; k < 31; k = k + 1) begin
            if (dut.u_regfile.registers[k] !== 64'd0) begin
                errors = errors + 1;
                $display("FAIL X%0d should be 0, got %0d",
                         k, $signed(dut.u_regfile.registers[k]));
            end
        end

        // Check data memory remains zero
        for (k = 0; k < 256; k = k + 1) begin
            if (dmem0.mem[k] !== 64'd0) begin
                errors = errors + 1;
                $display("FAIL mem[%0d] should be 0, got %0d",
                         k, $signed(dmem0.mem[k]));
            end
        end

        $display("----------------------------------------");

        if (errors == 0)
            $display("ALL CHECKS PASSED");
        else
            $display("%0d CHECK(S) FAILED", errors);

        $finish;

    end

endmodule