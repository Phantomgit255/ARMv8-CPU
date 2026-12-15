`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/15/2026 03:46:14 PM
// Design Name: 
// Module Name: tb_cache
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

module tb_cache;

    reg Clk;
    reg reset;

    reg [63:0] address;
    reg request;
    reg write_request;
    reg [63:0] write_data;

    wire cache_ready;
    wire [127:0] cache_data;

    wire mem_read_request;
    wire [63:0] mem_address;
    reg mem_ready;
    reg [127:0] mem_read_data;

    wire mem_write_request;
    wire [63:0] mem_write_data;

    // Cache under test
    cache DUT (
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

        .write_request(write_request),
        .write_data(write_data)
    );

    // Clock generation: 10 ns period
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end

    // Temporary main memory
    reg [127:0] memory [0:255];

    reg memory_busy;
    reg [3:0] delay_count;
    reg [63:0] saved_address;
    reg [63:0] saved_write_data;
    reg saved_write;

    integer read_count;
    integer write_count;
    integer i;

    // Initialize memory and memory-control signals
    initial begin
        mem_ready = 0;
        mem_read_data = 0;

        memory_busy = 0;
        delay_count = 0;
        saved_address = 0;
        saved_write_data = 0;
        saved_write = 0;

        read_count = 0;
        write_count = 0;

        for (i = 0; i < 256; i = i + 1) begin
            memory[i] = {
                (64'h1111000000000000 + i),
                (64'hAAAA000000000000 + i)
            };
        end
    end

    // Temporary memory transaction model
    always @(posedge Clk) begin
        if (reset) begin
            mem_ready <= 0;
            memory_busy <= 0;
            delay_count <= 0;
        end
        else begin

            // Keep response valid until cache drops its request
            if (mem_ready) begin
                if (!mem_read_request && !mem_write_request)
                    mem_ready <= 0;
            end

            // Process an outstanding transaction
            else if (memory_busy) begin
                if (delay_count == 0) begin

                    if (saved_write) begin
                        if (saved_address[3] == 0)
                            memory[saved_address[11:4]][63:0]
                                <= saved_write_data;
                        else
                            memory[saved_address[11:4]][127:64]
                                <= saved_write_data;
                    end
                    else begin
                        mem_read_data <=
                            memory[saved_address[11:4]];
                    end

                    mem_ready <= 1;
                    memory_busy <= 0;
                end
                else begin
                    delay_count <= delay_count - 1'b1;
                end
            end

            // Accept a new memory transaction
            else if (mem_read_request || mem_write_request) begin

                memory_busy <= 1;
                delay_count <= 4'd2;

                saved_address <= mem_address;
                saved_write_data <= mem_write_data;
                saved_write <= mem_write_request;

                if (mem_read_request)
                    read_count <= read_count + 1;

                if (mem_write_request)
                    write_count <= write_count + 1;
            end
        end
    end

    // Test sequence
    integer timeout;

    initial begin

        address = 0;
        request = 0;
        write_request = 0;
        write_data = 0;
        reset = 1;

        repeat (3) @(negedge Clk);
        reset = 0;

        repeat (2) @(negedge Clk);

        // TEST 1: Read miss
        $display("\nTEST 1: Read miss");

        address = 64'h20;
        request = 1;
        write_request = 0;

        timeout = 0;
        while (!cache_ready && timeout < 100) begin
            @(negedge Clk);
            timeout = timeout + 1;
        end

        if (cache_ready && cache_data == memory[2])
            $display("PASS: Read miss and refill");
        else
            $display("FAIL: Read miss and refill");

        request = 0;
        repeat (2) @(negedge Clk);

        // TEST 2: Read hit
        $display("\nTEST 2: Read hit");

        address = 64'h20;
        request = 1;

        @(negedge Clk);

        if (cache_ready && read_count == 1)
            $display("PASS: Read hit without another memory access");
        else
            $display("FAIL: Read hit");

        request = 0;
        repeat (2) @(negedge Clk);

        // TEST 3: Write hit
        $display("\nTEST 3: Write hit");

        address = 64'h28;
        write_data = 64'h123456789ABCDEF0;
        request = 1;
        write_request = 1;

        timeout = 0;
        while (!cache_ready && timeout < 100) begin
            @(negedge Clk);
            timeout = timeout + 1;
        end

        if (cache_ready &&
            cache_data[127:64] == 64'h123456789ABCDEF0 &&
            memory[2][127:64] == 64'h123456789ABCDEF0)
            $display("PASS: Write hit and write-through");
        else
            $display("FAIL: Write hit");

        request = 0;
        write_request = 0;
        repeat (2) @(negedge Clk);

        // TEST 4: Write miss
        $display("\nTEST 4: Write miss");

        address = 64'h50;
        write_data = 64'hFEDCBA9876543210;
        request = 1;
        write_request = 1;

        timeout = 0;
        while (!cache_ready && timeout < 100) begin
            @(negedge Clk);
            timeout = timeout + 1;
        end

        if (cache_ready &&
            memory[5][63:0] == 64'hFEDCBA9876543210)
            $display("PASS: Write miss without allocation");
        else
            $display("FAIL: Write miss");

        request = 0;
        write_request = 0;
        repeat (2) @(negedge Clk);

        // TEST 5: Read after write miss
        $display("\nTEST 5: Read after write miss");

        address = 64'h50;
        request = 1;

        timeout = 0;
        while (!cache_ready && timeout < 100) begin
            @(negedge Clk);
            timeout = timeout + 1;
        end

        if (cache_ready &&
            cache_data[63:0] == 64'hFEDCBA9876543210)
            $display("PASS: Read after write miss");
        else
            $display("FAIL: Read after write miss");

        request = 0;
        repeat (2) @(negedge Clk);
        
        
        // TEST 6: LRU replacement
        $display("\nTEST 6: LRU replacement");

        // Fill Way 0 with address 0x000
        address = 64'h000;
        request = 1;
        write_request = 0;

        timeout = 0;
        while (!cache_ready && timeout < 100) begin
            @(negedge Clk);
            timeout = timeout + 1;
        end

        request = 0;
        repeat (2) @(negedge Clk);

        // Fill Way 1 with address 0x080
        address = 64'h080;
        request = 1;

        timeout = 0;
        while (!cache_ready && timeout < 100) begin
            @(negedge Clk);
            timeout = timeout + 1;
        end

        request = 0;
        repeat (2) @(negedge Clk);

        // Access 0x000 to make Way 0 MRU
        address = 64'h000;
        request = 1;

        @(negedge Clk);

        request = 0;
        repeat (2) @(negedge Clk);

        // Access 0x100: should evict Way 1
        address = 64'h100;
        request = 1;

        timeout = 0;
        while (!cache_ready && timeout < 100) begin
            @(negedge Clk);
            timeout = timeout + 1;
        end

        request = 0;
        repeat (2) @(negedge Clk);

        // Check 0x000: should still be present
        address = 64'h000;
        request = 1;

        @(negedge Clk);

        if (cache_ready)
            $display("PASS: LRU retained recently accessed block");
        else
            $display("FAIL: LRU incorrectly evicted MRU block");

        request = 0;
        repeat (2) @(negedge Clk);

        // Check 0x080: should have been evicted
        address = 64'h080;
        request = 1;

        timeout = 0;
        while (!cache_ready && timeout < 100) begin
            @(negedge Clk);
            timeout = timeout + 1;
        end

        if (cache_ready && read_count == 6)
    $display("PASS: LRU evicted least recently used block");
else
    $display("FAIL: LRU replacement behavior");

        request = 0;
        write_request = 0;
        repeat (2) @(negedge Clk);
// TEST 7: Cache reset
$display("\nTEST 7: Cache reset");

// Reset the cache
reset = 1'b1;
@(negedge Clk);
reset = 1'b0;

// Read address 0x000 again.
// It must miss because reset invalidated all cache lines.
address = 64'h0000000000000000;
request = 1'b1;
write_request = 1'b0;

timeout = 0;
while (!cache_ready && timeout < 100) begin
    @(negedge Clk);
    timeout = timeout + 1;
end

if (cache_ready && read_count == 7)
    $display("PASS: Reset invalidated cached data");
else
    $display("FAIL: Cache reset behavior");

request = 1'b0;
@(negedge Clk);

        // Final results
        $display("\n========== MEMORY STATISTICS ==========");
        $display("Memory reads  = %0d", read_count);
        $display("Memory writes = %0d", write_count);

        $display("\n========== CACHE TESTS FINISHED ==========");

        #20;
        $finish;
    end

endmodule

