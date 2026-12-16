`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/16/2026 04:39:13 PM
// Design Name: 
// Module Name: tb_cache_counter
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

module tb_cache_counter;

    reg Clk;
    reg reset;
    reg [63:0] address;
    reg request;

    wire cache_ready;
    wire [127:0] cache_data;

    wire mem_read_request;
    wire [63:0] mem_address;
    wire mem_write_request;
    wire [63:0] mem_write_data;

    wire mem_ready;
    wire [127:0] mem_read_data;

    // Simple memory response model
    assign mem_ready = mem_read_request || mem_write_request;
    assign mem_read_data = 128'h123456789ABCDEF00123456789ABCDEF;

    cache DCache (
        .Clk(Clk),
        .reset(reset),
        .address(address),
        .request(request),
        .cache_ready(cache_ready),
        .cache_data(cache_data),
        .mem_read_request(mem_read_request),
        .mem_address(mem_address),
        .mem_ready(mem_ready),
        .mem_read_data(mem_read_data),
        .mem_write_request(mem_write_request),
        .mem_write_data(mem_write_data),
        .write_request(1'b0),
        .write_data(64'd0)
    );

    always #5 Clk = ~Clk;

    // Perform one read access and wait for completion
    task read_access;
        input [63:0] test_address;
        begin
            @(negedge Clk);
            address = test_address;
            request = 1'b1;

            wait(cache_ready == 1'b1);

            @(posedge Clk);
            #1;
            request = 1'b0;

            @(negedge Clk);
        end
    endtask

    initial begin
        Clk = 0;
        reset = 1;
        address = 0;
        request = 0;

        #20;
        reset = 0;

// All three addresses map to set 0.
// The cache has two ways per set.

read_access(64'h100);  // Miss: fills way 0
read_access(64'h180);  // Miss: fills way 1
read_access(64'h100);  // Hit: way 0
read_access(64'h200);  // Miss: evicts least recently used way
read_access(64'h100);  // Hit: should still be present
read_access(64'h180);  // Miss: should have been evicted
        #20;

        $display("\n========== CACHE COUNTER TEST ==========");
        $display("Accesses = %0d", DCache.access_count);
        $display("Hits     = %0d", DCache.hit_count);
        $display("Misses   = %0d", DCache.miss_count);

        if (DCache.access_count == 6 &&
            DCache.hit_count == 2 &&
            DCache.miss_count == 4)
            $display("PASS: Cache counters are correct.");
        else
            $display("FAIL: Cache counters are incorrect.");

        $display("========================================");

        $finish;
    end

endmodule
