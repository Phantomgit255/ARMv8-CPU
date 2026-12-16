`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/15/2026 01:17:47 PM
// Design Name: 
// Module Name: cache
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


module cache #(
    parameter CACHE_SIZE = 256,
    parameter BLOCK_SIZE = 16,
    parameter ASSOCIATIVITY = 2
    )(
        input wire Clk,
        input wire reset,
        input wire [63:0] address ,
        input wire request, //CPu to Cache
        output wire cache_ready, //Cache to CPU
        output wire [127:0] cache_data , //Cache to CPU
        
        output reg mem_read_request, //cahce to memory
        output reg [63:0] mem_address, //cache to memory
        input wire mem_ready, //memory to cache
        input wire [127:0] mem_read_data, //memory to cache
        output reg mem_write_request, //cache to memory
        output reg [63:0] mem_write_data,// cache to memory
        
        input wire write_request, //indicates that CPU is performing a store
        input wire [63:0] write_data //contains the 64 bit value being stored
        );
        localparam NUM_LINES = CACHE_SIZE/BLOCK_SIZE;
        localparam NUM_SETS = NUM_LINES/ASSOCIATIVITY;
        localparam OFFSET_BITS = 4;
        localparam INDEX_BITS = 3;
        localparam TAG_BITS = 57;
        localparam IDLE= 2'b00; //wait for a cache access
        localparam MISS = 2'b01; //A requested block is not in the cache
        localparam REFILL = 2'b10; //Recieve the block form main memory and store it     
        localparam WRITE = 2'b11;//Wait for main memory write to complete                      
        reg [56:0] tag_array[0:7][0:1];
        reg [127:0] data_array [0:7][0:1];
        reg valid_array [0:7][0:1];
        reg[1:0] lru_order [0:7]; //[1]: least recently used way, [0]: most recently used way
        
        wire [TAG_BITS-1:0] requested_tag;
        wire [INDEX_BITS-1:0] set_index;
        wire [OFFSET_BITS-1:0] block_offset;
        assign requested_tag = address[63:7];
        assign set_index = address[6:4];
        assign block_offset = address[3:0];
        
        wire way0_hit;
        wire way1_hit;
        wire cache_hit;
        wire hit_way;
        wire way0_invalid;
        wire way1_invalid;
        wire invalid_way_available;
        wire replacement_way;
        //a hit is only when its a valid bit and stored tag matches requested tag
        assign way0_hit = valid_array[set_index][0] && (tag_array[set_index][0] ==requested_tag); //set index is used to select the correct set
        assign way1_hit = valid_array[set_index][1] && (tag_array[set_index][1] ==requested_tag);
        assign cache_hit = way0_hit||way1_hit;
        assign hit_way = way1_hit;
         assign way0_invalid = !valid_array[set_index][0];
         assign way1_invalid = !valid_array[set_index][1];
         assign invalid_way_available = way0_invalid || way1_invalid;
         reg selected_way;
         always@(*) begin
            selected_way = 1'b0;
            if(way0_invalid)begin
                selected_way = 1'b0;
             end
             else if (way1_invalid) begin
                selected_way = 1'b1;
             end
             else begin
             selected_way = lru_order[set_index][1];
             end
             end
            reg[1:0] cache_state;
            integer access_count;
            integer hit_count;
            integer miss_count;
            reg access_pending;
            reg [63:0] pending_address;
            reg pending_write;
            reg [63:0] miss_address; //address that caused the muss
            reg [56:0] miss_tag; //tag of the requested block
            reg [2:0] miss_set; //set index of the requested block
            reg miss_way; //selected cache way for refill
            reg [127:0] refill_data;
            integer i,j;
            wire word_select;
             assign word_select = address[3]; //first 8 bytes have a offset 0000-0111, the next 8 bytes have an offset 1000-1111
             reg [63:0] selected_word;
             always@(*) begin
                if(word_select == 1'b0) begin
                    selected_word = cache_data[63:0];
                   end
                   else begin
                    selected_word = cache_data[127:64];
                    end
                end
            always @(posedge Clk) begin
                if (reset) begin
                    cache_state <= IDLE;
                    mem_write_request<=1'b0;
                    mem_write_data<= 64'd0;
                    miss_address <= 64'd0;
                    miss_tag <= 57'd0;
                    miss_set <= 3'd0;
                    miss_way <= 1'b0;
                    refill_data <= 128'd0;
                    mem_read_request <= 1'b0;
                    mem_write_request <= 1'b0;
                    mem_address <= 64'd0;
                    access_count <= 0;
                    hit_count <= 0;
                    miss_count <= 0;
                    access_pending <= 1'b0;
                    pending_address <= 64'd0;
                    pending_write <= 1'b0;
                    for(i=0; i<NUM_SETS; i=i+1) begin
                        for(j=0; j<ASSOCIATIVITY; j = j+1) begin
                          valid_array[i][j] <= 1'b0;
                   end
                   end
                    for(i =0; i< NUM_SETS; i = i+1)begin
                        lru_order[i] <= 2'b01;
                       end
                end
                else begin
                    case (cache_state)
                        IDLE: begin
                            mem_read_request <= 1'b0;
                            mem_write_request <= 1'b0;
                            if(request) begin
                               if(access_pending && (address == pending_address) && (write_request == pending_write)) begin  
                                    access_pending <= 1'b0; end
                                else begin
                                  access_count <= access_count + 1;
                                if(cache_hit)
                                    hit_count <= hit_count +1;
                                else
                                miss_count <= miss_count +1;
                                if(!cache_hit && !write_request) begin
                                    access_pending <= 1'b1;
                                    pending_address <= address;
                                    pending_write <= write_request;
                                    end
                                    else begin
                                        access_pending <= 1'b0;
                             end
                           end
                           end
                           else begin 
                           access_pending <= 1'b0;
                            end
                            if(cache_hit && request) begin
                                if(write_request) begin
                                    if(word_select == 1'b0) begin
                                        data_array[set_index][hit_way][63:0] <= write_data;
                                       end
                                     else begin
                                        data_array[set_index][hit_way][127:64] <= write_data;
                                        end
                                        
                                     mem_address<=address;
                                     mem_write_data<=write_data;
                                     cache_state<=WRITE;
                                     end
                                if(hit_way == 1'b0) begin
                                    lru_order[set_index]<=2'b10; //set way 0 as MRU
                               end
                               else begin
                                lru_order[set_index]<=2'b01; //set way 1 as MRU
                               end
                               end 
                            else if (request && !cache_hit) begin
                                if(write_request) begin 
                                //Write miss: No write allocations
                                mem_address<=address;
                                mem_write_data<=write_data;
                                cache_state<=WRITE;
                                end
                                else begin
                                miss_address <= address;
                                miss_tag <= requested_tag;
                                miss_set <= set_index;
                                miss_way <= selected_way;
                                cache_state <= MISS;
                                end
                                end
                                end
                            MISS:begin
                                mem_read_request <= 1'b1;
                                mem_address <= {miss_address[63:4], 4'b0000};
                                if(mem_ready) begin
                                refill_data <= mem_read_data;
                                    mem_read_request <= 1'b0;
                                    cache_state<=REFILL;
                                    end
                                    end
                            REFILL: begin
                                tag_array[miss_set][miss_way] <= miss_tag;
                                data_array[miss_set][miss_way] <= refill_data;
                                valid_array[miss_set][miss_way] <= 1'b1;
                                
                                if(miss_way == 1'b0) begin
                                    lru_order[miss_set]<=2'b10; //way 0 becomes MRU
                                  end
                                  else begin
                                    lru_order[miss_set] <= 2'b01; //way1 becomes MRU
                                    end
                                    cache_state <= IDLE;
                                end
                               
                               WRITE: begin
                                mem_write_request <= 1'b1;
                                if(mem_ready) begin
                                    mem_write_request <= 1'b0;
                                    cache_state<= IDLE;
                                    end
                                    end
                                default: begin
                                    cache_state<=IDLE;
                                    end
                                    endcase
                                    end
                                    end
         assign cache_ready = ((cache_state == IDLE) && request && cache_hit && !write_request) || ((cache_state == WRITE) && request && write_request &&mem_ready);
         assign cache_data = data_array[set_index][hit_way];
             
endmodule
