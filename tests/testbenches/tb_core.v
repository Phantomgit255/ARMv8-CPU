`timescale 1ns / 1ps

module tb_core;
    reg Clk = 0;
    reg reset = 1;

    wire [63:0] PC, DMemAddr, DMemWriteData, DMemReadData;
    wire [31:0] instruction;
    wire        DMemRead, DMemWrite;

    core dut(
        .Clk(Clk), .reset(reset),
        .instruction(instruction), .DMemReadData(DMemReadData),
        .PC(PC), .DMemAddr(DMemAddr), .DMemWriteData(DMemWriteData),
        .DMemRead(DMemRead), .DMemWrite(DMemWrite)
    );

    Imem #(.INIT_FILE("C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/program.hex"))
        imem0(.PC(PC), .instruction(instruction));

    dmem dmem0(
        .Clk(Clk), .Addr(DMemAddr), .WriteData(DMemWriteData),
        .MemRead(DMemRead), .MemWrite(DMemWrite), .ReadData(DMemReadData)
    );

    always #5 Clk = ~Clk;                         // 100 MHz clock

    integer cycles = 0;
    integer k;

    // Trace: one line per executed instruction, plus what it wrote
    always @(posedge Clk) if (!reset) begin
        $display("cycle %0d  PC=%0d  instr=%h", cycles, PC, instruction);
        if (dut.RegWrite && dut.RW != 5'd31)
            $display("             X%0d <= %0d", dut.RW, $signed(dut.wb_data));
        if (DMemWrite)
            $display("             MEM[%0d] <= %0d", DMemAddr, $signed(DMemWriteData));
        cycles <= cycles + 1;
    end

    // Watchdog: fires if the program never reaches "B ."
    initial begin
        #900;
        $display("TIMEOUT: never reached B . (bug, or program has no halt)");
        $finish;
    end

    initial begin
        repeat (2) @(posedge Clk);                // hold reset for 2 cycles
        #1 reset = 0;
        wait (instruction === 32'h14000000);      // 0x14000000 = B .
        #1;
        $display("---- HALT reached after %0d instructions ----", cycles);
        $display("Registers (nonzero only):");
        for (k = 0; k < 31; k = k + 1)
            if (dut.u_regfile.registers[k] !== 64'd0)
                $display("  X%0d = %0d  (0x%h)", k,
                         $signed(dut.u_regfile.registers[k]),
                         dut.u_regfile.registers[k]);
        $display("Data memory (nonzero words, first 8):");
        for (k = 0; k < 8; k = k + 1)
            if (dmem0.mem[k] !== 64'd0)
                $display("  mem[%0d] = %0d", k, $signed(dmem0.mem[k]));
        $finish;
    end
endmodule