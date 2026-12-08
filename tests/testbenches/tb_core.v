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

    Imem #(
        .INIT_FILE("C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/program.hex")
    ) imem0(.PC(PC), .instruction(instruction));

    dmem dmem0(
        .Clk(Clk), .Addr(DMemAddr), .WriteData(DMemWriteData),
        .MemRead(DMemRead), .MemWrite(DMemWrite), .ReadData(DMemReadData)
    );

    always #5 Clk = ~Clk;

    integer cycles = 0;
    integer errors = 0;
    integer k;
    reg [63:0] pc_before;
    reg [3:0]  cond_before;

    task check(input [127:0] name, input [63:0] got, input [63:0] expected);
        if (got !== expected) begin
            errors = errors + 1;
            $display("FAIL %0s: got %0d, expected %0d", name, $signed(got), $signed(expected));
        end else
            $display("PASS %0s = %0d", name, $signed(got));
    endtask

    // Trace each executed instruction
    always @(posedge Clk) begin
        if (!reset) begin
            $display("cycle %0d  PC=%0d  instr=%h  flags(NZCV)=%b",
                     cycles, PC, instruction, dut.u_setflags.Flags);

            if (dut.u_regfile.RegWr && dut.u_regfile.RW != 5'd31)
                $display("             X%0d <= %0d",
                         dut.u_regfile.RW, $signed(dut.u_regfile.BusW));

            if (DMemWrite)
                $display("             MEM[%0d] <= %0d",
                         DMemAddr, $signed(DMemWriteData));

            cycles <= cycles + 1;
        end
    end

    // B.cond logging
    always @(posedge Clk) begin
        if (!reset && dut.u_control.BCond) begin
            pc_before   = PC;
            cond_before = instruction[3:0];
            #1;
            $display("             B.cond cond=%b -> %0s (PC %0d -> %0d)",
                     cond_before,
                     (PC != pc_before + 64'd4) ? "TAKEN" : "not taken",
                     pc_before, PC);
        end
    end

    // Watchdog
    initial begin
        #5000;
        $display("TIMEOUT: never reached B . (bug, or program has no halt)");
        $finish;
    end

    // Reset, run to halt, then check results
    initial begin
        repeat (2) @(posedge Clk);
        #1 reset = 0;

        wait (instruction === 32'h14000000);
        #1;

        $display("----------------------------------------");
        $display("HALT reached after %0d instructions", cycles);

               // Expected results for test 3
        check("instr count", cycles, 64'd66);
        check("X1",  dut.u_regfile.registers[1],  64'd5);
        check("X2",  dut.u_regfile.registers[2],  64'd5);
        check("X3",  dut.u_regfile.registers[3],  64'd3);
        check("X4",  dut.u_regfile.registers[4],  64'h7FFF_FFFF_FFFF_FFFF);
        check("X5",  dut.u_regfile.registers[5],  64'hFFFF_FFFF_FFFF_FFFF);
        check("X6",  dut.u_regfile.registers[6],  64'd1);
        check("X7",  dut.u_regfile.registers[7],  64'd5);
        check("X8",  dut.u_regfile.registers[8],  64'd2);
        check("X9",  dut.u_regfile.registers[9],  64'd0);
        check("X10", dut.u_regfile.registers[10], 64'd7);
        check("X11", dut.u_regfile.registers[11], 64'd0);
        check("X12", dut.u_regfile.registers[12], 64'd15);
        check("X13", dut.u_regfile.registers[13], 64'd15);
        check("X20 (fail counter)", dut.u_regfile.registers[20], 64'd0);
        check("flags", {60'd0, dut.u_setflags.Flags}, 64'd0);
        check("mem[2]", dmem0.mem[2], 64'd15);

        for (k = 18; k < 31; k = k + 1)
            if (dut.u_regfile.registers[k] !== 64'd0) begin
                errors = errors + 1;
                $display("FAIL X%0d should be 0, got %0d", k, $signed(dut.u_regfile.registers[k]));
            end
        for (k = 0; k < 256; k = k + 1)
    if (k != 2 && dmem0.mem[k] !== 64'd0) begin
        errors = errors + 1;
        $display("FAIL mem[%0d] should be 0, got %0d",
                 k, $signed(dmem0.mem[k]));
    end
            if (dmem0.mem[k] !== 64'd0) begin
                errors = errors + 1;
                $display("FAIL mem[%0d] should be 0, got %0d", k, $signed(dmem0.mem[k]));
            end
        $display("----------------------------------------");
        if (errors == 0) $display("ALL CHECKS PASSED");
        else             $display("%0d CHECK(S) FAILED", errors);
        $finish;
    end

endmodule