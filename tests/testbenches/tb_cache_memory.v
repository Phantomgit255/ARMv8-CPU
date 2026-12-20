`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/15/2026 04:26:25 PM
// Design Name: 
// Module Name: tb_cache_memory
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

module tb_cache_memory;

reg Clk;
reg reset;

reg mem_read_request;
reg [63:0] mem_address;
wire mem_ready;
wire [127:0] mem_read_data;

reg mem_write_request;
reg [63:0] mem_write_data;

integer timeout;
integer read_cycles;

reg [127:0] received_data;

// Memory under test
cache_memory #(
    .MEMORY_SIZE(4096),
    .MEMORY_LATENCY(3),
    .LOAD_PROGRAM(0)
) DUT (
    .Clk(Clk),
    .reset(reset),

    .mem_read_request(mem_read_request),
    .mem_address(mem_address),
    .mem_ready(mem_ready),
    .mem_read_data(mem_read_data),

    .mem_write_request(mem_write_request),
    .mem_write_data(mem_write_data)
);

// Clock generation: 10 ns period
initial begin
    Clk = 1'b0;
    forever #5 Clk = ~Clk;
end

// Read task
task read_block;
    input [63:0] address_in;
    output [127:0] data_out;

    integer cycles;

    begin
        @(negedge Clk);

        mem_address = address_in;
        mem_read_request = 1'b1;

        cycles = 0;

        while (mem_ready !== 1'b1 && cycles < 50) begin
            @(negedge Clk);
            cycles = cycles + 1;
        end

        if (mem_ready === 1'b1) begin
            data_out = mem_read_data;
            read_cycles = cycles;
        end
        else begin
            data_out = 128'd0;
            read_cycles = -1;
        end

        @(negedge Clk);
        mem_read_request = 1'b0;

        while (mem_ready !== 1'b0)
            @(negedge Clk);
    end
endtask

// Write task
task write_word;
    input [63:0] address_in;
    input [63:0] data_in;

    integer cycles;

    begin
        @(negedge Clk);

        mem_address = address_in;
        mem_write_data = data_in;
        mem_write_request = 1'b1;

        cycles = 0;

        while (mem_ready !== 1'b1 && cycles < 50) begin
            @(negedge Clk);
            cycles = cycles + 1;
        end

        if (mem_ready === 1'b1)
            $display("Write completed after %0d cycles", cycles);
        else
            $display("FAIL: Write timeout");

        @(negedge Clk);
        mem_write_request = 1'b0;

        while (mem_ready !== 1'b0)
            @(negedge Clk);
    end
endtask

// Main test sequence
initial begin

    reset = 1'b1;

    mem_read_request = 1'b0;
    mem_write_request = 1'b0;
    mem_address = 64'd0;
    mem_write_data = 64'd0;

    read_cycles = 0;
    received_data = 128'd0;

    $display("\n========== CACHE MEMORY TESTS ==========");

    // Reset
    repeat (2) @(negedge Clk);
    reset = 1'b0;

    @(negedge Clk);

    // TEST 1: Read initialized memory
    $display("\nTEST 1: Initial memory read");

    read_block(64'h20, received_data);

    if (received_data == 128'd0)
        $display("PASS: Memory initializes to zero");
    else
        $display("FAIL: Memory initialization");

    // TEST 2: Write lower 64-bit word
    $display("\nTEST 2: Lower 64-bit write");

    write_word(64'h20, 64'hAAAAAAAA11111111);

    read_block(64'h20, received_data);

    if (received_data[63:0] == 64'hAAAAAAAA11111111)
        $display("PASS: Lower 64-bit write");
    else
        $display("FAIL: Lower 64-bit write");

    // TEST 3: Write upper 64-bit word
    $display("\nTEST 3: Upper 64-bit write");

    write_word(64'h28, 64'hBBBBBBBB22222222);

    read_block(64'h20, received_data);

    if (received_data[127:64] == 64'hBBBBBBBB22222222)
        $display("PASS: Upper 64-bit write");
    else
        $display("FAIL: Upper 64-bit write");

    // TEST 4: Verify both words together
    $display("\nTEST 4: Complete 128-bit block");

    if (received_data == {
        64'hBBBBBBBB22222222,
        64'hAAAAAAAA11111111
    })
        $display("PASS: Both words stored correctly");
    else
        $display("FAIL: 128-bit block contents");

    // TEST 5: Read another memory block
    $display("\nTEST 5: Independent memory block");

    read_block(64'h40, received_data);

    if (received_data == 128'd0)
        $display("PASS: Different memory block is independent");
    else
        $display("FAIL: Memory block independence");

    // TEST 6: Check configurable memory latency
    $display("\nTEST 6: Memory latency");

    read_block(64'h20, received_data);

    if (read_cycles == 4)
        $display("PASS: Memory latency is 4 cycles");
    else
        $display("FAIL: Unexpected latency (%0d cycles)", read_cycles);

    // TEST 7: Reset behavior
    $display("\nTEST 7: Reset behavior");

    reset = 1'b1;
    repeat (2) @(negedge Clk);
    reset = 1'b0;

    read_block(64'h20, received_data);

    if (received_data == {
        64'hBBBBBBBB22222222,
        64'hAAAAAAAA11111111
    })
        $display("PASS: Reset preserves memory contents");
    else
        $display("FAIL: Reset behavior");

    $display("\n========== MEMORY TESTS FINISHED ==========");

    #20;
    $finish;

end

endmodule
