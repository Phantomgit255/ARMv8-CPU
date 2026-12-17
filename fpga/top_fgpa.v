`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/17/2026 01:25:49 PM
// Design Name: 
// Module Name: top_fgpa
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


module top_fgpa(
    input wire Clk,
    input wire reset,
    input wire [5:0] debug_select,
    output reg [7:0] debug_led
    );
    
    wire [63:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [63:0] debug_dmem_addr;
    wire [63:0] debug_dmem_wdata;
    wire [63:0] debug_dmem_rdata;
    wire debug_dmem_read;
    wire debug_dmem_write;
    
    top_cache #(.MEMORY_SIZE(4096), .MEMORY_LATENCY(5), .LOAD_PROGRAM(1)) 
    CPU (.Clk(Clk), .reset(reset), .debug_pc(debug_pc), .debug_instruction(debug_instruction), .debug_dmem_addr(debug_dmem_addr),.debug_dmem_wdata(debug_dmem_wdata),.debug_dmem_rdata(debug_dmem_rdata),
     .debug_dmem_read(debug_dmem_read),.debug_dmem_write(debug_dmem_write));
     
     always@(*) begin
        case(debug_select)
            0: debug_led = debug_pc[7:0];
            1: debug_led = debug_pc[15:8];
            2: debug_led = debug_pc[23:16];
            3: debug_led = debug_pc[31:24];
            4: debug_led = debug_pc[39:32];
            5: debug_led = debug_pc[47:40];
            6: debug_led = debug_pc[55:48];
            7: debug_led = debug_pc[63:56];
             8:  debug_led = debug_instruction[7:0];
            9:  debug_led = debug_instruction[15:8];
            10: debug_led = debug_instruction[23:16];
            11: debug_led = debug_instruction[31:24];
            12: debug_led = debug_dmem_addr[7:0];
            13: debug_led = debug_dmem_addr[15:8];
            14: debug_led = debug_dmem_addr[23:16];
            15: debug_led = debug_dmem_addr[31:24];
            16: debug_led = debug_dmem_addr[39:32];
            17: debug_led = debug_dmem_addr[47:40];
            18: debug_led = debug_dmem_addr[55:48];
            19: debug_led = debug_dmem_addr[63:56];
              20: debug_led = debug_dmem_wdata[7:0];
            21: debug_led = debug_dmem_wdata[15:8];
            22: debug_led = debug_dmem_wdata[23:16];
            23: debug_led = debug_dmem_wdata[31:24];
            24: debug_led = debug_dmem_wdata[39:32];
            25: debug_led = debug_dmem_wdata[47:40];
            26: debug_led = debug_dmem_wdata[55:48];
            27: debug_led = debug_dmem_wdata[63:56];
            28: debug_led = debug_dmem_rdata[7:0];
            29: debug_led = debug_dmem_rdata[15:8];
            30: debug_led = debug_dmem_rdata[23:16];
            31: debug_led = debug_dmem_rdata[31:24];
            32: debug_led = debug_dmem_rdata[39:32];
            33: debug_led = debug_dmem_rdata[47:40];
            34: debug_led = debug_dmem_rdata[55:48];
            35: debug_led = debug_dmem_rdata[63:56];
             36: debug_led = {7'b0, debug_dmem_read};
            37: debug_led = {7'b0, debug_dmem_write};
        default: debug_led = 8'b0;
        endcase
        end

endmodule
