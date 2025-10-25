module cpu
import types::*;
(
    input   logic           clk,
    input   logic           rst,

    output  logic   [31:0]      bmem_addr,
    output  logic               bmem_read,
    output  logic               bmem_write,
    output  logic   [63:0]      bmem_wdata,
    input   logic               bmem_ready,

    input   logic   [31:0]      bmem_raddr,
    input   logic   [63:0]      bmem_rdata,
    input   logic               bmem_rvalid,
    //branch predictor
    output logic commit_valid_tb,
    output logic commit_is_branch_tb,
    output logic commit_mispred_tb
);
    //Local Signals
    logic [31:0]  pc, pc_next, queue_data;
    logic [5:0]   pc_next_bits;
    logic         queue_full, queue_empty;
    logic [63:0]  order, order_next;
  
    // logic [31:0]  br_imm;
    // logic         br_s;
    logic [31:0]  jal_imm, rat_rdy;
    logic         jal;
    logic [63:0]  br_order;

    // memory
    logic [31:0]  imem_rdata, dmem_rdata, dmem_wdata, dfp_addr_i, dfp_addr_d, dfp_addr, dmem_addr;
    logic         imem_resp, dmem_resp, dfp_resp_i, dfp_read_i, dfp_write_i, dfp_resp_d, dfp_read_d, dfp_write_d, dfp_resp, dfp_read, dfp_write, mem_busy;
    logic [3:0]   imem_rmask, dmem_rmask, dmem_wmask;
    logic [255:0] dfp_rdata_i, dfp_wdata_i, dfp_rdata_d, dfp_wdata_d, dfp_rdata, dfp_wdata;

    logic [31:0]  dmem_wdata_reg, dmem_rdata_reg, dmem_addr_st, dmem_addr_ld, dmem_addr_full_reg, dmem_addr_full_ld;
    logic [3:0]   dmem_rmask_reg, dmem_wmask_reg;
    logic         dmem_resp_ld, dmem_resp_st;

    // prf & rob
    logic [7:0]   prf_head, prf_tail, prf_tail_next;
    logic         prf_full, rob_full;

    logic [5:0]   rob_head, rob_tail;
    rob_reg_t     rob_reg_out;

    logic [6:0]   rs1_paddr, rs2_paddr, rs1_chk, rs2_chk;
    logic [4:0]   rnm_rd_addr, rs1_addr, rs2_addr;
    logic         rs1_rdy, rs2_rdy, rnm_en, fin_commit,  rs1_valid, rs2_valid, arf_ld, free_rf;

    // for alu
    logic         alu_br_rs_full;
    logic [31:0]  alu_br_rs1_v, alu_br_rs2_v, alu_br_rs1_v_2, alu_br_rs2_v_2;
    logic [6:0]   alu_br_rs1_s, alu_br_rs2_s, alu_br_rs1_s_2, alu_br_rs2_s_2;

    // for mul

    logic         mul_div_rs_full, mul_busy, mul_en, mul_tc;
    logic [31:0]  mul_div_rs1_v,   mul_div_rs2_v;
    logic [32:0]  mul_op_a,    mul_op_b;
    logic [6:0]   mul_div_rs1_s,   mul_div_rs2_s , mul_rs1_s, mul_rs2_s;
    logic [65:0]  mul_result;

    // // for div
    logic         div_rs_full, div_busy, div_zero, div_en;
    logic [31:0]  div_rs1_v, div_rs2_v;
    logic [32:0]  div_quo, div_remain, div_op_a, div_op_b;
    logic [6:0]   div_rs1_s, div_rs2_s;

    //for br
    logic         br_rs_full, br_mispred , br_pred , br_wen , br_result;
    logic [5:0]   pht_index_out;
    logic  [5:0]  pht_write;

    logic [1:0]   pht_ctr_out;
    logic [1:0]   br_ctr_in;

    logic [31:0]  br_rs1_v, br_rs2_v, br_dest;
    logic [6:0]   br_rs1_s, br_rs2_s;

    // commit
    logic [6:0]   cm_paddr;
    logic [4:0]   cm_addr;

    // mem
    logic         mem_stall, cm_store, ld_busy, ld_rs_full;
    logic [31:0]  mem_rs1_v, mem_rs2_v, ld_rs1_v, ld_rs1_v_reg, mem_rs1_v_reg, mem_rs2_v_reg;
    logic [6:0]   mem_rs1_s, mem_rs2_s, ld_rs1_s, rrat_rd_paddr;

    logic [4:0]   cm_rs1_addr, cm_rs2_addr;
    logic         cm_rs1_rdy, cm_rs2_rdy;
    cdb_reg_t     mem_cdb;
  
    //rrat
    logic [6:0] rrat_paddr [31:0];
    logic [31:0]      rrat_rdy;

    //stall logic?
    logic         rd_stall;

    assign prf_full = (prf_head[7] != prf_tail[7]) && (prf_head[6:0] == prf_tail[6:0]);

    logic         rst_n;
    assign        rst_n = ~rst;

    // Registers
    if_id_t     if_id_reg, if_id_reg_next;
    id_rd_t     id_rd_reg, id_rd_reg_next;
    rd_iss_ex_t rd_iss_reg;

    rd_iss_ex_t alu_br_iss_ex_reg, alu_br_iss_ex_reg_2;
    ex_wb_t     alu_br_ex_wb_reg, alu_br_ex_wb_reg_next, alu_br_ex_wb_reg_2, alu_br_ex_wb_reg_next_2;
    cdb_reg_t   alu_br_cdb, alu_br_cdb_2;

    rd_iss_ex_t mul_iss_ex_reg;
    ex_wb_t     mul_ex_wb_reg, mul_ex_wb_reg_next;
    cdb_reg_t   mul_div_cdb;

    rd_iss_ex_t div_iss_ex_reg;
    ex_wb_t     div_ex_wb_reg, div_ex_wb_reg_next;
    cdb_reg_t   div_cdb;

    rd_iss_ex_t ld_iss_ex_reg;
    ex_wb_t     ld_ex_wb_reg, ld_ex_wb_reg_next;

    // for monitering
    rvfi_mon_t  rvfi_cm_reg;
    assign commit_valid_tb = rvfi_cm_reg.valid;
    assign commit_is_branch_tb = rvfi_cm_reg.is_branch;
    assign commit_mispred_tb = rvfi_cm_reg.br_mispred;
    assign mul_div_rs1_s = (mul_iss_ex_reg.valid) ? mul_rs1_s : div_rs1_s;
    assign mul_div_rs2_s = (mul_iss_ex_reg.valid) ? mul_rs2_s : div_rs2_s;

    always_ff @(posedge clk) begin
        if (rst) begin
            pc <= 32'haaaaa000;
            order <= '0;

            if_id_reg <='0;
            id_rd_reg <= '0;

            alu_br_ex_wb_reg  <= '0;
            alu_br_ex_wb_reg_2  <= '0;
            mul_ex_wb_reg  <= '0;
            div_ex_wb_reg  <= '0;
            ld_ex_wb_reg   <= '0;

            prf_head <= 8'd32;
            prf_tail <= 8'd32;
        end
        else if (rd_stall) begin
            alu_br_ex_wb_reg  <= alu_br_ex_wb_reg_next;
            alu_br_ex_wb_reg_2  <= alu_br_ex_wb_reg_next_2;
            mul_ex_wb_reg  <= mul_ex_wb_reg_next;
            div_ex_wb_reg  <= div_ex_wb_reg_next;
            ld_ex_wb_reg   <= ld_ex_wb_reg_next;

            if (free_rf) begin
                if(prf_head[6:0]==7'd95) begin
                    prf_head <= prf_head + 8'd65;
                end
                else prf_head <= prf_head + 8'd1;
            end
        end
        else if (br_mispred) begin
            prf_head <= 8'd32;
            prf_tail <= 8'd32;
            order <= br_order + 64'd1;
            pc <= (jal | br_mispred) ? {(br_mispred) ? br_dest :(pc + jal_imm - 32'd4)} : pc + 32'd4;
            if_id_reg <= if_id_reg_next;
            id_rd_reg <= id_rd_reg_next;
            alu_br_ex_wb_reg  <= alu_br_ex_wb_reg_next;
            alu_br_ex_wb_reg_2  <= alu_br_ex_wb_reg_next_2;
            mul_ex_wb_reg  <= mul_ex_wb_reg_next;
            div_ex_wb_reg  <= div_ex_wb_reg_next;
            ld_ex_wb_reg   <= ld_ex_wb_reg_next;
        end
        else begin
            pc <= pc_next;
            order <= order_next;

            if_id_reg <= if_id_reg_next;
            id_rd_reg <= id_rd_reg_next;

            alu_br_ex_wb_reg  <= alu_br_ex_wb_reg_next;
            alu_br_ex_wb_reg_2  <= alu_br_ex_wb_reg_next_2;
            mul_ex_wb_reg  <= mul_ex_wb_reg_next;
            div_ex_wb_reg  <= div_ex_wb_reg_next;
            ld_ex_wb_reg   <= ld_ex_wb_reg_next;

            if (free_rf) begin
                if(prf_head[6:0]==7'd95) prf_head <= prf_head + 8'd65;
                else prf_head <= prf_head + 8'd1;
            end 
            prf_tail <= prf_tail_next;
        end
    end

    assign imem_rmask = (rst|br_mispred|jal)? '0:'1;

    if_stage if_stage_i (
        // .clk(clk),
        // .rst(rst),
        .pc (pc),
        .pc_next (pc_next),
        .pc_next_bits(pc_next_bits),
        .order(order),
        .jal(jal),
        // .br_s(br_s),
        // .br_imm(br_imm),
        .jal_imm(jal_imm),
        .br_mispred(br_mispred),
        // .br_result(br_result),
        .br_dest(br_dest),
        .order_next(order_next),
        .imem_resp (imem_resp),
        .imem_rdata (imem_rdata),
        .if_id(if_id_reg_next),
        .br_pred(br_pred),
        .pht_index_out(pht_index_out),
        .pht_ctr_out(pht_ctr_out)
    );

    gshare_predictor gshare_predictor_i (
        .clk(clk),
        .rst(rst),
        .pc_next_bits(pc_next_bits),
        .br_wen(br_wen),
        .br_result(br_result),
        .br_pht_index(pht_write),
        .br_pred(br_pred),
        .pht_index_out(pht_index_out),
        .br_ctr_in(br_ctr_in),
        .pht_ctr_out(pht_ctr_out)
    );
    id_stage id_stage_i (
        .if_id (if_id_reg),
        .jal(jal),
        .jal_imm(jal_imm),
        // .br_s(br_s),
        // .br_imm(br_imm),
        .br_mispred(br_mispred),
        .id_rd (id_rd_reg_next)
    );

    rd_stage rd_stage_i (
        //CPU
        .id_rd(id_rd_reg),
        .prf_full(prf_full),
        .rd_stall(rd_stall),
        .prf_tail_next(prf_tail_next),
        .prf_tail(prf_tail),
        .br_mispred(br_mispred),
        
        //RS
        .alu_br_rs_full(alu_br_rs_full),
        .mul_div_rs_full(mul_div_rs_full),
        .mem_rs_full(ld_rs_full),

        //ROB
        .rob_tail(rob_tail),
        .rob_full(rob_full),

        //CDB
        .alu_br_cdb(alu_br_cdb),
        .alu_br_cdb_2(alu_br_cdb_2),
        .mul_div_cdb(mul_div_cdb),
        .mem_cdb(mem_cdb),

        //PRF
        .rs1_valid(rs1_valid), .rs2_valid(rs2_valid),
        .rs1_chk(rs1_chk), .rs2_chk(rs2_chk),

        //RAT
        .rs1_paddr(rs1_paddr),
        .rs2_paddr(rs2_paddr),
        .rs1_rdy(rs1_rdy),
        .rs2_rdy(rs2_rdy),
        .rs1_addr(rs1_addr),
        .rs2_addr(rs2_addr),
        .rnm_en(rnm_en),
        .rnm_rd_addr(rnm_rd_addr),
        
        .rd_iss(rd_iss_reg)
    );

    iss_stage_alu_br iss_stage_alu_i (
        .clk(clk),
        .rst(rst),

        .rd_iss(rd_iss_reg),
        .rs_full(alu_br_rs_full),
        .br_mispred(br_mispred),

        .iss_ex(alu_br_iss_ex_reg),
        .iss_ex_2(alu_br_iss_ex_reg_2) ,.alu_br_cdb_2(alu_br_cdb_2),

        .alu_br_cdb(alu_br_cdb), .mul_div_cdb(mul_div_cdb), .mem_cdb(mem_cdb)
    );

    iss_stage_mul_div iss_stage_mul_div_i (
        .clk(clk),
        .rst(rst),

        .rd_iss(rd_iss_reg),
        .rs_full(mul_div_rs_full),
        .br_mispred(br_mispred),

        .busy_mul(mul_busy),
        .busy_div(div_busy),
        .iss_ex_mul(mul_iss_ex_reg),
        .iss_ex_div(div_iss_ex_reg),

        .alu_br_cdb(alu_br_cdb), .alu_br_cdb_2(alu_br_cdb_2), .mul_div_cdb(mul_div_cdb), .mem_cdb(mem_cdb)
    );

    ld_iss_stage #(
        .RS_TYPE    (mem)
    ) ld_iss_stage_i (
        .clk(clk),
        .rst(rst),

        .rd_iss(rd_iss_reg),
        .rs_full(ld_rs_full),
        .br_mispred(br_mispred),

        .rs1_v(ld_rs1_v),
        .rs1_s(ld_rs1_s),
        .rs1_v_reg(ld_rs1_v_reg),
        .dmem_addr_full_ld(dmem_addr_full_ld),

        .busy(ld_busy),
        .iss_ex(ld_iss_ex_reg),
        .cm_store(cm_store), 

        .alu_br_cdb(alu_br_cdb), .alu_br_cdb_2(alu_br_cdb_2), .mul_div_cdb(mul_div_cdb), .mem_cdb(mem_cdb)
    );

    alu_br_ex_stage alu_ex_stage_i (
        .iss_ex(alu_br_iss_ex_reg),

        .br_mispred(br_mispred),

        .rs1_v(alu_br_rs1_v), .rs2_v(alu_br_rs2_v),

        .rs1_s(alu_br_rs1_s), .rs2_s(alu_br_rs2_s),

        .ex_wb(alu_br_ex_wb_reg_next)
    );

    alu_br_ex_stage alu_ex_stage_i2 (
        .iss_ex(alu_br_iss_ex_reg_2),

        .br_mispred(br_mispred),

        .rs1_v(alu_br_rs1_v_2), .rs2_v(alu_br_rs2_v_2),

        .rs1_s(alu_br_rs1_s_2), .rs2_s(alu_br_rs2_s_2),

        .ex_wb(alu_br_ex_wb_reg_next_2)
    );

    mul_ex_stage mul_ex_stage_i (
        .clk(clk),
        .rst(rst),
        .iss_ex(mul_iss_ex_reg),
        .busy(mul_busy),
        .br_mispred(br_mispred),

        .mul_result(mul_result),
        .op_a_reg(mul_op_a), .op_b_reg(mul_op_b),
        .mul_en(mul_en), .mul_tc(mul_tc),

        .rs1_v(mul_div_rs1_v), .rs2_v(mul_div_rs2_v),

        .rs1_s(mul_rs1_s), .rs2_s(mul_rs2_s),

        .ex_wb(mul_ex_wb_reg_next)
    );
    
    div_ex_stage div_ex_stage_i (
        .clk(clk),
        .rst(rst),
        .iss_ex(div_iss_ex_reg),

        .busy(div_busy),
        .br_mispred(br_mispred),

        .div_quo(div_quo), .div_remain(div_remain),
        .op_a_reg(div_op_a), .op_b_reg(div_op_b),
        .div_zero(div_zero),
        .div_en(div_en),

        .rs1_v(mul_div_rs1_v), .rs2_v(mul_div_rs2_v),

        .rs1_s(div_rs1_s), .rs2_s(div_rs2_s),

        .ex_wb(div_ex_wb_reg_next)
    );

    ld_ex_stage ld_ex_stage_i (
        .iss_ex(ld_iss_ex_reg),

        .busy(ld_busy),
        .br_mispred(br_mispred),

        .rs1_v(ld_rs1_v_reg),
        .dmem_addr_full(dmem_addr_full_ld),

        .ex_wb(ld_ex_wb_reg_next),

        .dmem_addr(dmem_addr_ld), .dmem_resp(dmem_resp_ld), .dmem_rdata(dmem_rdata_reg), .dmem_rmask(dmem_rmask_reg)
    );

    wb_stage alu_br_wb_stage_i (
        .ex_wb(alu_br_ex_wb_reg),
        .br_mispred(br_mispred),
        .cdb_reg(alu_br_cdb)
    );

    wb_stage alu_br_wb_stage_i_2 (
        .ex_wb(alu_br_ex_wb_reg_2),
        .br_mispred(br_mispred),
        .cdb_reg(alu_br_cdb_2)
    );

    wb_stage_mul_div mul_div_wb_stage_i (
        .ex_wb_mul(mul_ex_wb_reg),
        .ex_wb_div(div_ex_wb_reg),
        .br_mispred(br_mispred),
        .cdb_reg(mul_div_cdb)
    );

    wb_stage ld_wb_stage_i (
        .ex_wb(ld_ex_wb_reg),
        .br_mispred(br_mispred),
        .cdb_reg(mem_cdb)
    );
        
    cm_stage cm_stage_i (
        // .clk(clk),
        // .rst(rst),
        .rob_reg(rob_reg_out),
        .commit_out(fin_commit),
        .rd_paddr(cm_paddr),
        .rd_addr(cm_addr),
        .free_rf(free_rf),
        .rrat_rd_paddr(rrat_rd_paddr),

        .dmem_addr_full(dmem_addr_full_reg),

        // rob
        .mem_stall(mem_stall),

        // prf
        .rs1_v(mem_rs1_v_reg),
        .rs2_v(mem_rs2_v_reg),
        // .rs1_s(mem_rs1_s),
        // .rs2_s(mem_rs2_s),

        // // rat
        // .rs1_addr(cm_rs1_addr),
        // .rs2_addr(cm_rs2_addr),
        // .rs1_rdy(cm_rs1_rdy),
        // .rs2_rdy(cm_rs2_rdy),

        // cache
        .dmem_addr(dmem_addr_st), .dmem_wdata(dmem_wdata_reg), .dmem_wmask(dmem_wmask_reg), .dmem_resp(dmem_resp_st),
      
        .br_order(br_order),
        .br_dest(br_dest),
        .br_mispred(br_mispred),
        .br_result(br_result),
        .br_wen(br_wen),
        .pht_write(pht_write),
        .br_ctr_in(br_ctr_in),
        .rvfi_cm_reg(rvfi_cm_reg),
        .cm_store(cm_store)
    );

    regfile regfile_i (
        .clk(clk),
        .rst(rst),
        .free_rf(free_rf),
        .prf_head(prf_head),
        .arf_ld(arf_ld),
        .cm_addr(cm_addr),
        .cm_paddr(cm_paddr),
        .br_mispred(br_mispred),
        .rrat_rdy(rrat_rdy),
        .rat_rdy(rat_rdy),
        .rrat_paddr(rrat_paddr),
        .alu_br_cdb(alu_br_cdb), .alu_br_cdb_2(alu_br_cdb_2), .mul_div_cdb(mul_div_cdb), .mem_cdb(mem_cdb),

        .rs1_chk(rs1_chk), .rs2_chk(rs2_chk),
        .rs1_valid(rs1_valid), .rs2_valid(rs2_valid),

        .rs1_s_0(alu_br_rs1_s), .rs2_s_0(alu_br_rs2_s),
        .rs1_v_0(alu_br_rs1_v), .rs2_v_0(alu_br_rs2_v),

        .rs1_s_1(mul_div_rs1_s), .rs2_s_1(mul_div_rs2_s),
        .rs1_v_1(mul_div_rs1_v), .rs2_v_1(mul_div_rs2_v),

        // .rs1_s_2(div_rs1_s), .rs2_s_2(div_rs2_s),
        // .rs1_v_2(div_rs1_v), .rs2_v_2(div_rs2_v),

        .rs1_s_3(mem_rs1_s), .rs2_s_3(mem_rs2_s),
        .rs1_v_3(mem_rs1_v), .rs2_v_3(mem_rs2_v),

        .rs1_s_4(alu_br_rs1_s_2), .rs2_s_4(alu_br_rs2_s_2),
        .rs1_v_4(alu_br_rs1_v_2), .rs2_v_4(alu_br_rs2_v_2),

        .rs1_s_5(ld_rs1_s),
        .rs1_v_5(ld_rs1_v)
    );

    rat rat_i (
        .clk(clk),
        .rst(rst),
        .rnm_en(rnm_en),
        .rnm_rd_addr(rnm_rd_addr),
        .prf_tail(prf_tail),
        .commit(fin_commit),
        .cm_addr(cm_addr),
        .cm_paddr(cm_paddr),

        .cm_rs1_addr(cm_rs1_addr), .cm_rs2_addr(cm_rs2_addr),
        .cm_rs1_rdy(cm_rs1_rdy), .cm_rs2_rdy(cm_rs2_rdy),

        .rs1_addr(rs1_addr),
        .rs2_addr(rs2_addr),
        .rs1_paddr(rs1_paddr),
        .rs2_paddr(rs2_paddr),
        
        // .rs1_addr_m(rs1_addr_m),
        // .rs2_addr_m(rs2_addr_m),
        // .rs1_paddr_m(rs1_paddr_m),
        // .rs2_paddr_m(rs2_paddr_m),
        .rs1_rdy(rs1_rdy),
        .rs2_rdy(rs2_rdy),
        .arf_ld(arf_ld),
        .br_mispred(br_mispred),
        // .rrat_paddr(rrat_paddr),
        .rrat_rdy(rrat_rdy),
        .rat_rdy(rat_rdy)
    );

    rrat rrat_i (
        .clk(clk),
        .rst(rst),
        .commit(fin_commit),
        .br_mispred(br_mispred),
        .cm_addr(cm_addr),
        .cm_paddr(rrat_rd_paddr),
        .arf_ld(arf_ld),
        .rrat_paddr(rrat_paddr),
        .rrat_rdy(rrat_rdy)
    );

    rob rob_i (
        .clk(clk),
        .rst(rst),
        .full(rob_full),
        .br_mispred(br_mispred),
        // .empty(),
        .instr_reg_in(rd_iss_reg),
        .enqueue(rd_iss_reg.valid),
        .rob_tail(rob_tail),    
        .cdb_reg_alu_br(alu_br_cdb),
        .cdb_reg_alu_br_2(alu_br_cdb_2),
        .cdb_reg_mul_div(mul_div_cdb),
        .cdb_reg_mem(mem_cdb),
        .rob_reg_out(rob_reg_out),
        .rob_head(rob_head),
        .mem_stall(mem_stall),
        
        .rs1_s(mem_rs1_s),
        .rs2_s(mem_rs2_s),
        .rs1_v(mem_rs1_v),
        .rs2_v(mem_rs2_v),
        .rs1_v_reg(mem_rs1_v_reg),
        .rs2_v_reg(mem_rs2_v_reg),
        .dmem_addr_full(dmem_addr_full_reg),

        // rat
        .rs1_addr(cm_rs1_addr),
        .rs2_addr(cm_rs2_addr),
        .rs1_rdy(cm_rs1_rdy),
        .rs2_rdy(cm_rs2_rdy)
    );

    icache icache_i(
        .clk(clk),
        .rst(rst),

        .ufp_addr(pc),
        .ufp_rmask(imem_rmask),
        .ufp_wmask(4'b0000),
        .ufp_wdata(32'd0),
        .ufp_resp(imem_resp),
        .ufp_rdata(imem_rdata),

        .dfp_rdata(dfp_rdata_i),
        .dfp_resp (dfp_resp_i),
        .dfp_addr(dfp_addr_i),
        .dfp_read(dfp_read_i),
        .dfp_write(dfp_write_i),
        .dfp_wdata(dfp_wdata_i)
    );

    dcache dcache_i(
        .clk(clk),
        .rst(rst),

        .ufp_addr(dmem_addr),
        .ufp_rmask(dmem_rmask),
        .ufp_wmask(dmem_wmask),
        .ufp_wdata(dmem_wdata),
        .ufp_resp(dmem_resp),
        .ufp_rdata(dmem_rdata),

        .dfp_rdata(dfp_rdata_d),
        .dfp_resp (dfp_resp_d),
        .dfp_addr(dfp_addr_d),
        .dfp_read(dfp_read_d),
        .dfp_write(dfp_write_d),
        .dfp_wdata(dfp_wdata_d)
    );

    cacheline_adapter cacheline_adapter_i (
        .clk(clk),
        .rst(rst),

        .dfp_addr(dfp_addr),
        .dfp_read(dfp_read),
        .dfp_write(dfp_write),
        .dfp_wdata(dfp_wdata),
        .dfp_rdata(dfp_rdata),
        .dfp_resp(dfp_resp),

        .bmem_rdata(bmem_rdata),
        .bmem_raddr(bmem_raddr),
        .bmem_ready(bmem_ready),
        .bmem_rvalid(bmem_rvalid),
        .bmem_addr(bmem_addr),
        .bmem_read(bmem_read),
        .bmem_write(bmem_write),
        .bmem_wdata(bmem_wdata),
        .br_mispred(br_mispred),
        .mem_busy(mem_busy)
    );

    cache_arbiter cache_arbiter_i (
        .clk(clk),
        .rst(rst),

        // From I-Cache
        .dfp_addr_i(dfp_addr_i),
        .dfp_read_i(dfp_read_i),
        .dfp_write_i(dfp_write_i),
        .dfp_wdata_i(dfp_wdata_i),
        .dfp_resp_i(dfp_resp_i),
        .dfp_rdata_i(dfp_rdata_i),

        // From D-Cache
        .dfp_addr_d(dfp_addr_d),
        .dfp_read_d(dfp_read_d),
        .dfp_write_d(dfp_write_d),
        .dfp_wdata_d(dfp_wdata_d),
        .dfp_resp_d(dfp_resp_d),
        .dfp_rdata_d(dfp_rdata_d),

        // To cacheline_adapter
        .dfp_addr(dfp_addr),
        .dfp_read(dfp_read),
        .dfp_write(dfp_write),
        .dfp_wdata(dfp_wdata),
        .dfp_rdata(dfp_rdata),
        .dfp_resp(dfp_resp),
        .mem_busy(mem_busy)
    );

    cache_access_arbiter cache_access_arbiter_i (
        .clk(clk),
        .rst(rst),

        // ld
        .dmem_addr_ld(dmem_addr_ld),
        .dmem_rmask_reg(dmem_rmask_reg),
        .dmem_rdata_reg(dmem_rdata_reg),
        .dmem_resp_ld(dmem_resp_ld),

        // st
        .dmem_addr_st(dmem_addr_st),
        .dmem_wdata_reg(dmem_wdata_reg),
        .dmem_wmask_reg(dmem_wmask_reg),
        .dmem_resp_st(dmem_resp_st),

        // dcache
        .dmem_addr(dmem_addr),
        .dmem_wdata(dmem_wdata),
        .dmem_rmask(dmem_rmask),
        .dmem_wmask(dmem_wmask),
        .dmem_rdata(dmem_rdata),
        .dmem_resp(dmem_resp)
    );

    DW_mult_pipe #(
        .a_width(33),
        .b_width(33),
        .num_stages(5)
    ) multiplier (
        .clk     (clk),
        .rst_n   (rst_n),
        .en      (mul_en),
        .tc      (mul_tc),
        .a       (mul_op_a),
        .b       (mul_op_b),
        .product (mul_result)
    );

    DW_div_pipe #(
        .a_width(33),
        .b_width(33),
        .num_stages(17),
        .tc_mode(1)
    ) divider (
        .clk         (clk),
        .rst_n       (rst_n),
        .en          (div_en),
        .a           (div_op_a),
        .b           (div_op_b),
        .quotient    (div_quo),
        .remainder   (div_remain),
        .divide_by_0 (div_zero)
    );

    logic           monitor_valid;
    logic   [63:0]  monitor_order;
    logic   [31:0]  monitor_inst;
    logic   [4:0]   monitor_rs1_addr;
    logic   [4:0]   monitor_rs2_addr;
    logic   [31:0]  monitor_rs1_rdata;
    logic   [31:0]  monitor_rs2_rdata;
    logic           monitor_regf_we;
    logic   [4:0]   monitor_rd_addr;
    logic   [31:0]  monitor_rd_wdata;
    logic   [31:0]  monitor_pc_rdata;
    logic   [31:0]  monitor_pc_wdata;
    logic   [31:0]  monitor_mem_addr;
    logic   [3:0]   monitor_mem_rmask;
    logic   [3:0]   monitor_mem_wmask;
    logic   [31:0]  monitor_mem_rdata;
    logic   [31:0]  monitor_mem_wdata;

    assign monitor_valid     = rvfi_cm_reg.valid    ;
    assign monitor_order     = rvfi_cm_reg.order    ;
    assign monitor_inst      = rvfi_cm_reg.inst     ;
    assign monitor_rs1_addr  = rvfi_cm_reg.rs1_addr ;
    assign monitor_rs2_addr  = rvfi_cm_reg.rs2_addr ;
    assign monitor_rs1_rdata = rvfi_cm_reg.rs1_rdata;
    assign monitor_rs2_rdata = rvfi_cm_reg.rs2_rdata;
    assign monitor_rd_addr   = rvfi_cm_reg.regf_we ? rvfi_cm_reg.rd_addr : 5'd0;
    assign monitor_rd_wdata  = rvfi_cm_reg.rd_wdata ;
    assign monitor_pc_rdata  = rvfi_cm_reg.pc_rdata ;
    assign monitor_pc_wdata  = rvfi_cm_reg.pc_wdata ;
    assign monitor_mem_addr  = rvfi_cm_reg.mem_addr ;
    assign monitor_mem_rmask = rvfi_cm_reg.mem_rmask;
    assign monitor_mem_wmask = rvfi_cm_reg.mem_wmask;
    assign monitor_mem_rdata = rvfi_cm_reg.mem_rdata;
    assign monitor_mem_wdata = rvfi_cm_reg.mem_wdata;

endmodule : cpu