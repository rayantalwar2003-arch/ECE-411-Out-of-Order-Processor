module rd_stage 
import types::*;
(
    // decode
    input  id_rd_t     id_rd,

    // cpu
    input  logic [7:0] prf_tail,
    input  logic       prf_full,
    input  logic       br_mispred,

    output logic       rd_stall,
    output logic [7:0] prf_tail_next,
     
    // rat
    input  logic [6:0] rs1_paddr, rs2_paddr,
    input  logic       rs1_rdy, rs2_rdy,
    
    output logic [4:0] rnm_rd_addr,
    output logic       rnm_en,
    output logic [4:0] rs1_addr, rs2_addr,

    // iss(rs)
    input  logic       alu_br_rs_full, mul_div_rs_full, mem_rs_full,  
    output rd_iss_ex_t rd_iss,

    // cdb
    input  cdb_reg_t   alu_br_cdb, alu_br_cdb_2, mul_div_cdb, mem_cdb,

    // prf
    input  logic       rs1_valid, rs2_valid,

    output logic [6:0] rs1_chk, rs2_chk,

    // rob
    input  logic [5:0] rob_tail,
    input  logic       rob_full
);
    logic [6:0]  opcode;
    logic [4:0]  rd_addr;
    logic        rnm_stall, dp_stall;

    logic        rs1_cdb_match, rs2_cdb_match;

    assign opcode      = id_rd.inst[6:0];
    assign rd_addr     = id_rd.inst[11:7];
 
    assign rs1_addr    = id_rd.inst[19:15];
    assign rs2_addr    = id_rd.inst[24:20];
    assign rd_stall    = dp_stall || rnm_stall || rob_full;

    assign rs1_chk     = rs1_paddr;
    assign rs2_chk     = rs2_paddr;

    assign rs1_cdb_match = (rs1_paddr == alu_br_cdb.rd_paddr && alu_br_cdb.done) || (rs1_paddr == alu_br_cdb_2.rd_paddr && alu_br_cdb_2.done) || (rs1_paddr == mul_div_cdb.rd_paddr && mul_div_cdb.done) || (rs1_paddr == mem_cdb.rd_paddr && mem_cdb.done);
    assign rs2_cdb_match = (rs2_paddr == alu_br_cdb.rd_paddr && alu_br_cdb.done) || (rs2_paddr == alu_br_cdb_2.rd_paddr && alu_br_cdb_2.done) || (rs2_paddr == mul_div_cdb.rd_paddr && mul_div_cdb.done) || (rs2_paddr == mem_cdb.rd_paddr && mem_cdb.done);

    always_comb begin
        rd_iss     = '0;
        rnm_stall  = '0;
        dp_stall   = '0;

        rnm_en      = '0;
        rnm_rd_addr = '0;
 
        prf_tail_next = prf_tail;

        if (id_rd.valid & ~br_mispred) begin
            rd_iss.pc         = id_rd.pc;
            rd_iss.inst       = id_rd.inst;
            rd_iss.order      = id_rd.order;
            rd_iss.valid      = id_rd.valid;
            rd_iss.funct_unit = id_rd.funct_unit;
            rd_iss.imm        = id_rd.imm;
            rd_iss.rs1_use    = id_rd.rs1_use;
            rd_iss.rs2_use    = id_rd.rs2_use;
            rd_iss.regf_we    = id_rd.regf_we;        
            rd_iss.rob_addr   = rob_tail[4:0];
            rd_iss.pht_index_out = id_rd.pht_index_out;
            rd_iss.br_pred   = id_rd.br_pred;
            rd_iss.pht_ctr_out = id_rd.pht_ctr_out;
            // rd_iss.is_branch   = id_rd.is_branch;
            
            if (id_rd.rs1_use) begin
                if(rs1_rdy) rd_iss.rs1_paddr = {2'b0, rs1_addr};
                else rd_iss.rs1_paddr = rs1_paddr;

                rd_iss.rs1_rdy = rs1_rdy || rs1_valid || rs1_cdb_match;
            end
            if (id_rd.rs2_use) begin
                if(rs2_rdy) rd_iss.rs2_paddr = {2'b0, rs2_addr};
                else rd_iss.rs2_paddr = rs2_paddr;
                rd_iss.rs2_rdy = rs2_rdy || rs2_valid || rs2_cdb_match;
            end
            if (id_rd.regf_we) begin
                if (prf_full) begin
                    rnm_stall = '1;
                    rd_iss.valid = '0;
                end 
                else if (rd_stall) begin
                    rd_iss.valid = '0;
                end
                else begin
                    rnm_en = '1;
                    rnm_rd_addr = rd_addr;
                    rd_iss.rd_paddr = prf_tail[6:0];
                    if (prf_tail[6:0] == 7'd95) prf_tail_next = prf_tail + 8'd65;
                    else prf_tail_next = prf_tail + 8'd1;
                end
            end

            unique case (id_rd.funct_unit)
                alu: if (alu_br_rs_full) begin dp_stall = '1; rd_iss.valid = '0;end
                mem: if (mem_rs_full) begin dp_stall = '1; rd_iss.valid = '0; end
                br : if (alu_br_rs_full)  begin dp_stall = '1; rd_iss.valid = '0; end
                mul: if (mul_div_rs_full) begin dp_stall = '1; rd_iss.valid = '0; end
                div: if (mul_div_rs_full) begin dp_stall = '1; rd_iss.valid = '0; end
                default : dp_stall = '0;
            endcase

            if (rob_full) rd_iss.valid = '0;
        end
    end
    
endmodule : rd_stage