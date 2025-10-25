module if_stage 
import types::*;
(
    // input logic         clk,
    // input logic         rst,
    input logic  [31:0] pc,
    input logic  [31:0] imem_rdata,
    input logic         imem_resp,
    input logic  [63:0] order,
    input logic         jal,
    input logic  [31:0] jal_imm,
    input logic         br_mispred,
    input logic  [31:0] br_dest,
    output logic [63:0] order_next,
    output logic [31:0] pc_next,
    output if_id_t      if_id,


    //gshare
    input  logic        br_pred,
    output logic  [5:0] pc_next_bits,
    input logic   [5:0] pht_index_out,
    input logic   [1:0] pht_ctr_out
);

    logic [31:0] br_imm;
    logic        is_branch;


    always_comb begin
        if_id = '0;
        if_id.pc = pc;
        is_branch = '0;

        if (imem_resp) begin
            is_branch = (imem_rdata[6:0] == op_b_br);
            if_id.valid = (jal | br_mispred) ? '0 : '1;
            if_id.inst = imem_rdata;
            if_id.order = order;
            if_id.pht_index_out = pht_index_out;  
            if_id.pht_ctr_out   = pht_ctr_out;
            if_id.br_pred = br_pred;

            br_imm = (is_branch) ? {{19{imem_rdata[31]}}, imem_rdata[31], imem_rdata[7], imem_rdata[30:25], imem_rdata[11:8], 1'b0}: '0;
           //all possible cases for pc_next

           if(br_mispred) pc_next = br_dest;
           else if (jal)  pc_next = pc + jal_imm - 32'd4;
           else if (is_branch && br_pred) pc_next = pc + br_imm;
           else pc_next = pc + 32'd4;
            
            order_next = (jal) ? order : order + 1'b1;
        end
        else begin
            order_next = order;
            pc_next = (jal)? (pc + jal_imm - 32'd4) :pc;
        end
        
        // pc_next_bits = (order  !=  0) ? pc_next[3:0] : pc[3:0];   //for gshare
        pc_next_bits = pc_next[5:0];
    end
    
endmodule : if_stage