`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/15/2026 03:54:54 PM
// Design Name: 
// Module Name: cache_memory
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

// blocks = 4096/16 = 256 blocks
//index bits = log2(256) = 8 bits
//offset bits = log2(16) = 4 bits
module cache_memory #(
    parameter MEMORY_SIZE = 4096, //4 KB by default
    parameter MEMORY_LATENCY = 5,
    parameter LOAD_PROGRAM = 1 )( //no of cycles to memory takes to respond
    input wire Clk,
    input wire reset,
    
    //Read Interface
    input wire mem_read_request, //cache requests a 128 bit block
    input wire [63:0] mem_address, //address of the requested block
    output reg mem_ready, //indicated that the memory operation is done
    output reg [127:0] mem_read_data, //128 bit block returned to cache
    
    //Write
    input wire mem_write_request, //cache requests a 64 bit write
    input wire [63:0] mem_write_data // 64 bit value to write
    );
    
    localparam TOTAL_MEMORY_SIZE = 2*MEMORY_SIZE;
    localparam NUM_BLOCKS = TOTAL_MEMORY_SIZE/16;
    reg [127:0] memory [0:NUM_BLOCKS-1]; //stores the actual 128 bit block
    localparam IDLE = 2'b00;
    localparam BUSY = 2'b01;
    localparam DONE = 2'b10;
    reg[1:0] memory_state;
    reg [63:0] saved_address; //stores the reqyested addres while the memory is busy
    wire [63:0] saved_block_index;
    assign saved_block_index = saved_address >> 4;
    reg [63:0] saved_write_data; //stores the data being written
    reg saved_write_request; //distinguishes reads from writes
    integer delay_count; //counts the cycles until the operation completes
    integer i;
    initial begin
        for(i =0; i< NUM_BLOCKS; i=i+1) begin
            memory[i] = 128'd0;
            end
          if(LOAD_PROGRAM) begin
            memory[0] = {
    32'hF9008003,
    32'h9B027C23,
    32'hD28000E2,
    32'hD2800C81
};
        
        memory[1] = {
    32'h9AC20CC7,
    32'hCB0103E6,
    32'h9AC20C25,
    32'h9AC20864
};
        
        memory[2] = { 32'hD280018A,
        32'hD2800029,
        32'h9ADF0828,
        32'hD2800C68};
        
        memory[3] = {
         32'h9AC229AE,
        32'hCB0B03ED,
        32'h9AC2256C,
        32'h9ACA212B};
        
memory[4] = {
    32'hF9408411,
    32'hF900840E,
    32'hF9408010,
    32'h9AC225AF
};
        
        
        memory[5] = {
         96'd0,
        32'h14000000};
        end
        end
            
     always@(posedge  Clk) begin
        if(reset) begin
            memory_state <= IDLE;
            mem_ready <= 1'b0;
            mem_read_data <= 128'd0;
            saved_address<=64'd0;
            saved_write_data <= 64'd0;
            saved_write_request <= 1'b0;
            delay_count<=0;
            end
            else begin
                case (memory_state)
                    IDLE:begin
                        mem_ready <= 1'b0;
                        if(mem_read_request || mem_write_request) begin
                            saved_address <= mem_address;
                            saved_write_data<=mem_write_data;
                            saved_write_request <= mem_write_request;
                            delay_count <= MEMORY_LATENCY;
                            memory_state<=BUSY;
                            end 
                            end
                       BUSY:begin
                        if(delay_count>1) begin
                            delay_count <= delay_count -1;
                            end
                          else begin
                            if(saved_write_request) begin
                                if(saved_address[3] == 1'b0)
                                    memory[saved_block_index][63:0] <= saved_write_data;
                                    else
                                         memory[saved_block_index][127:64] <= saved_write_data;
                                   end
                                   else begin
                                    mem_read_data <= memory[saved_block_index];
                                    end
                                    mem_ready <= 1'b1;
                                    memory_state <= DONE;
                                    end
                                    end
                             DONE: begin
                                    if(!mem_read_request && !mem_write_request) begin
                                        mem_ready <= 1'b0;
                                        memory_state <= IDLE;
                                        end
                                        end
                                        default:begin
                                            memory_state <= IDLE;
                                          end
                                      endcase
                                  end
                                 end
endmodule
