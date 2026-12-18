`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/15/2026 04:33:45 PM
// Design Name: 
// Module Name: top_cache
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


module top_cache #(
    parameter MEMORY_SIZE = 4096,
    parameter MEMORY_LATENCY = 5,
    parameter LOAD_PROGRAM = 1,
     parameter PROGRAM_FILE = "C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/program.hex")(
    input wire Clk,
    input wire reset,
    output wire [63:0] debug_pc,
    output wire [31:0] debug_instruction,
    output wire [63:0] debug_dmem_addr,
    output wire [63:0] debug_dmem_wdata,
    output wire [63:0] debug_dmem_rdata,
    output wire debug_dmem_read,
    output wire debug_dmem_write 
    );
    
    wire [31:0] instruction;
    wire[63:0] PC;
    wire [63:0] DMemAddr;
    wire[63:0] DMemWriteData;
    wire [63:0] DMemReadData;
    wire DMemRead; 
    wire DMemWrite;
    wire ICacheReady; //tells CPU the requested Instruction is ready
    wire [127:0] ICacheData; //128 bit cache block
    wire ICacheMemRead; //Requests a block from main memory
    wire[63:0] ICacheMemAddr; //Address of the requested blcok
    reg ICacheMemReady; //Indicated the main memory completed the request
    reg [127:0] ICacheMemReadData;//returns the 128 bitblock from memory
    
    wire DCacheReady; //tells the CPU when a data operation is complete
    wire [127:0] DCacheData; //Holds the 128 bit cache block
    wire DCacheMemRead; //Requests a block from main memory
    wire DCacheMemWrite; //Requestsa write to main memory
    wire [63:0] DCacheMemAddr; //Address of te requested operation
    wire [63:0] DCacheMemWriteData; //64 bit data begin written
    reg DCacheMemReady; //Indicated the main memory completed the operation
    reg [127:0] DCacheMemReadData; //Returns the 128 bit block from memory
    
    //we need these interfaces for the memory arbiter, as both caches share one main memory we need to decide which one 
    //gets priority.
    reg mem_read_request;
    reg mem_write_request;
    reg [63:0] mem_address;
    reg [63:0] mem_write_data;
    wire mem_ready;
    wire [127:0] mem_read_data;
    
    localparam ARB_IDLE = 2'b00;
    localparam ARB_I_BUSY = 2'b01;
    localparam ARB_D_BUSY = 2'b10;
    localparam ARB_WB_BUSY = 2'b11;
    reg [1:0] arb_state;
    reg wb_valid;
    reg [63:0] wb_address;
    reg [63:0] wb_data;
    wire wb_accept = DCacheMemWrite && !wb_valid && (arb_state != ARB_WB_BUSY) && (arb_state != ARB_D_BUSY);
    always@(*) begin 
        mem_read_request  = 1'b0;
        mem_write_request = 1'b0;
        mem_address = 64'd0;
        mem_write_data = 64'd0;
         ICacheMemReady = 1'b0;
        ICacheMemReadData = 128'd0;
        DCacheMemReady = wb_accept;
        DCacheMemReadData = 128'd0;
        
        case(arb_state)
            ARB_IDLE: begin
                end
             ARB_I_BUSY: begin
                mem_read_request = ICacheMemRead;
                mem_address = ICacheMemAddr;
                ICacheMemReady = mem_ready;
                ICacheMemReadData = mem_read_data;
             end
             ARB_D_BUSY: begin
                mem_read_request = DCacheMemRead;
                mem_address = DCacheMemAddr + MEMORY_SIZE;
                DCacheMemReady = mem_ready;
                DCacheMemReadData = mem_read_data;
                end
             ARB_WB_BUSY: begin
                mem_write_request = wb_valid;
                mem_address = wb_address + MEMORY_SIZE;
                mem_write_data = wb_data;
                end
                default: begin
                end
                endcase
                end
                
  always@(posedge Clk) begin
    if(reset) begin
        arb_state <= ARB_IDLE;
        wb_valid <= 1'b0;
        wb_address <= 64'd0;
        wb_data <= 64'd0;
        
      end
      else begin 
        if(wb_accept) begin
            wb_valid <= 1'b1;
            wb_address <= DCacheMemAddr;
            wb_data<=DCacheMemWriteData;
          end
        case(arb_state)
            ARB_IDLE: begin
                if(wb_valid) begin 
                    arb_state <= ARB_WB_BUSY;
                    end
                else if(DCacheMemRead) begin
                    arb_state <= ARB_D_BUSY;
                end
                else if (ICacheMemRead) begin
                    arb_state <= ARB_I_BUSY;
                    end
                    end 
                 ARB_I_BUSY: begin
                    if(mem_ready) begin
                        arb_state<=ARB_IDLE;
                      end
                   end
               ARB_D_BUSY: begin
                if(mem_ready) begin
                        arb_state<=ARB_IDLE;
                      end
                   end
               ARB_WB_BUSY: begin
                if(mem_ready) begin
                    wb_valid <= 1'b0;
                    arb_state <= ARB_IDLE;
                    end
                    end
                   default: begin
                    arb_state<=ARB_IDLE;
                  end
                 endcase
                end
                end
                
    core_pipeline#(
        .USE_CACHE(1)) CPU(
        .Clk(Clk), .reset(reset), .ICacheReady(ICacheReady), .DCacheReady(DCacheReady), . instruction(instruction), .PC(PC),
        .DMemReadData(DMemReadData), .DMemAddr(DMemAddr), .DMemWriteData(DMemWriteData), .DMemRead(DMemRead), .DMemWrite(DMemWrite));
        
        // Instruction cache
cache #( .CACHE_SIZE(256), .BLOCK_SIZE(16), .ASSOCIATIVITY(2)
) ICache (.Clk(Clk), .reset(reset), .address(PC), .request(1'b1), .cache_ready(ICacheReady),  .cache_data(ICacheData),
 .mem_read_request(ICacheMemRead), .mem_address(ICacheMemAddr), .mem_ready(ICacheMemReady), .mem_read_data(ICacheMemReadData),.mem_write_request(),
    .mem_write_data(),  .write_request(1'b0), .write_data(64'd0)
);
//[starting_but +: width], used to identify which out of the 4 instructions
assign instruction = ICacheData[PC[3:2] * 32 +: 32];
// Data cache
cache #(.CACHE_SIZE(256),.BLOCK_SIZE(16),.ASSOCIATIVITY(2)
) DCache (.Clk(Clk),.reset(reset),.address(DMemAddr), .request(DMemRead || DMemWrite), .cache_ready(DCacheReady),.cache_data(DCacheData), .mem_read_request(DCacheMemRead),
    .mem_address(DCacheMemAddr), .mem_ready(DCacheMemReady),.mem_read_data(DCacheMemReadData),.mem_write_request(DCacheMemWrite),
    .mem_write_data(DCacheMemWriteData), .write_request(DMemWrite), .write_data(DMemWriteData)
);
//Each 16 byte block conatins two 64-bit words, we used this to identify which block to choose.
assign DMemReadData = DCacheData[DMemAddr[3]* 64+:64]; 

// Shared main memory
cache_memory #( .MEMORY_SIZE(MEMORY_SIZE), .MEMORY_LATENCY(MEMORY_LATENCY),.LOAD_PROGRAM(LOAD_PROGRAM), .PROGRAM_FILE(PROGRAM_FILE)
) MainMemory ( .Clk(Clk), .reset(reset),  .mem_read_request(mem_read_request),.mem_address(mem_address),.mem_ready(mem_ready),.mem_read_data(mem_read_data),
.mem_write_request(mem_write_request), .mem_write_data(mem_write_data)
);
assign debug_pc = PC;
assign debug_instruction = instruction;
assign debug_dmem_addr = DMemAddr;
assign debug_dmem_wdata = DMemWriteData;
assign debug_dmem_rdata = DMemReadData;
assign debug_dmem_read = DMemRead;
assign debug_dmem_write = DMemWrite;


endmodule
