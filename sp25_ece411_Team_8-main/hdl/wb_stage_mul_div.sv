module wb_stage_mul_div 
import types::*;
(
    input  ex_wb_t    ex_wb_mul,
    input  ex_wb_t    ex_wb_div,
    input  logic      br_mispred,
    output cdb_reg_t  cdb_reg
);

ex_wb_t ex_wb;

assign ex_wb = (ex_wb_mul.valid) ? ex_wb_mul:ex_wb_div;

    always_comb begin
        cdb_reg  = '0;
        
        if ((ex_wb.valid)& ~br_mispred) begin
            cdb_reg.done = '1;
            cdb_reg.rob_addr = ex_wb.rob_addr;
            cdb_reg.br_dest  = ex_wb.br_dest;
            cdb_reg.br_mispred = ex_wb.br_mispred;
            cdb_reg.br_result  = ex_wb.br_result;
            cdb_reg.pht_index_out = ex_wb.pht_index_out;
            cdb_reg.pht_ctr_out = ex_wb.pht_ctr_out;

            if (ex_wb.regf_we) begin
                cdb_reg.regf_we  = '1;
                cdb_reg.rd_data  = ex_wb.rd_data;
                cdb_reg.rd_paddr = ex_wb.rd_paddr;
                cdb_reg.rd_addr  = ex_wb.inst[11:7];
            end

            cdb_reg.rvfi_reg.valid     = ex_wb.valid;
            // cdb_reg.rvfi_reg.order     = ex_wb.order;
            // cdb_reg.rvfi_reg.inst      = ex_wb.inst;
            cdb_reg.rvfi_reg.rs1_addr  = ex_wb.rs1_use ? ex_wb.inst[19:15] : '0;
            cdb_reg.rvfi_reg.rs2_addr  = ex_wb.rs2_use ? ex_wb.inst[24:20] : '0;
            cdb_reg.rvfi_reg.rs1_rdata = ex_wb.rs1_rdata;
            cdb_reg.rvfi_reg.rs2_rdata = ex_wb.rs2_rdata;
            cdb_reg.rvfi_reg.regf_we   = ex_wb.regf_we;
            cdb_reg.rvfi_reg.rd_addr   = ex_wb.inst[11:7];
            cdb_reg.rvfi_reg.rd_wdata  = ex_wb.rd_data;
            cdb_reg.rvfi_reg.pc_rdata  = ex_wb.pc;

            // branch
            cdb_reg.rvfi_reg.pc_wdata  = (ex_wb.br_mispred | ex_wb.inst[6:0]==op_b_jal) ? ex_wb.br_dest : ex_wb.pc + 32'd4;
            
            // memory
            cdb_reg.rvfi_reg.mem_addr  = ex_wb.mem_addr;
            cdb_reg.rvfi_reg.mem_rmask = ex_wb.mem_rmask;
            cdb_reg.rvfi_reg.mem_rdata = ex_wb.mem_rdata;
        end
    end
    
endmodule : wb_stage_mul_div