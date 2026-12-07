
`timescale 1ns / 1ps

module tb_core;

    reg Clk = 0;
    reg reset = 1;

    wire [63:0] PC, DMemAddr, DMemWriteData, DMemReadData;
    wire [31:0] instruction;
    wire DMemRead, DMemWrite;

    core dut(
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
    integer k;
    reg [63:0] pc_before;

    // Trace each executed instruction
    always @(posedge Clk) begin
        if (!reset) begin

            $display("cycle %0d  PC=%0d  instr=%h  flags(NZCV)=%b",
                     cycles, PC, instruction, dut.u_setflags.Flags);

            // Register write logging
            if (dut.u_regfile.RegWr && dut.u_regfile.RW != 5'd31)
                $display("             X%0d <= %0d",
                         dut.u_regfile.RW,
                         $signed(dut.u_regfile.BusW));

            // Data memory write logging
            if (DMemWrite)
                $display("             MEM[%0d] <= %0d",
                         DMemAddr, $signed(DMemWriteData));

            // SDIV DEBUG
            if (instruction[31:21] == 11'b10011010110 &&
                instruction[15:10] == 6'b000011) begin

                $display("------------ SDIV DEBUG ------------");
                $display("Instruction = %h", instruction);
                $display("funct       = %b", instruction[15:10]);
                $display("ALUOp       = %b", dut.ALUOp);
                $display("BusA        = %0d", $signed(dut.BusA));
                $display("ALU_b       = %0d", $signed(dut.ALU_b));
                $display("ALU_Result  = %0d", $signed(dut.ALU_Result));
                $display("------------------------------------");

            end

            cycles <= cycles + 1;
        end
    end

    // B.cond logging
    always @(posedge Clk) begin
        if (!reset && dut.u_control.BCond) begin

            pc_before = PC;
            #1;

            $display("             B.cond cond=%b -> %s (PC %0d -> %0d)",
                     instruction[3:0],
                     (PC != pc_before + 64'd4) ? "TAKEN" : "not taken",
                     pc_before, PC);
        end
    end

    // Watchdog
    initial begin
        #900;
        $display("TIMEOUT: never reached B . (bug, or program has no halt)");
        $finish;
    end

    // Reset and program completion
    initial begin

        repeat (2) @(posedge Clk);
        #1 reset = 0;

        wait (instruction === 32'h14000000);
        #1;

        $display("----------------------------------------");
        $display("HALT reached after %0d instructions", cycles);
        $display("Final flags NZCV = %b", dut.u_setflags.Flags);

        $display("Registers (nonzero only):");

        for (k = 0; k < 31; k = k + 1) begin
            if (dut.u_regfile.registers[k] !== 64'd0)
                $display("  X%0d = %0d (0x%h)",
                         k,
                         $signed(dut.u_regfile.registers[k]),
                         dut.u_regfile.registers[k]);
        end

        $display("Data memory (nonzero words, first 8):");

        for (k = 0; k < 8; k = k + 1) begin
            if (dmem0.mem[k] !== 64'd0)
                $display("  mem[%0d] = %0d",
                         k, $signed(dmem0.mem[k]));
        end

        $display("----------------------------------------");
        $finish;
    end

endmodule
