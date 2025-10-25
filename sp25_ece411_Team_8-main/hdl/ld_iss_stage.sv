module ld_iss_stage
import types::*;
#(
    parameter NUM_ENTRIES = 32,
    parameter funct_unit_t RS_TYPE = mem,
    localparam PTR_WIDTH = $clog2(NUM_ENTRIES)
)
(
    // cpu
    input  logic       clk,
    input  logic       rst,
    input  logic       br_mispred,
    
    // rd
    input  rd_iss_ex_t rd_iss,
    output logic       rs_full,

    // funct unit (ex)
    input  logic       busy,

    output rd_iss_ex_t iss_ex,

    // cm stage(store)
    input  logic       cm_store,

    // prf
    input  logic [31:0] rs1_v,

    output logic [6:0]  rs1_s,
    output logic [31:0] rs1_v_reg,
    output logic [31:0] dmem_addr_full_ld,
    
    // cdb(wb)
    input  cdb_reg_t   alu_br_cdb,
    input  cdb_reg_t   alu_br_cdb_2,
    input  cdb_reg_t   mul_div_cdb,
    input  cdb_reg_t   mem_cdb  
);

    rd_iss_ex_t rs[NUM_ENTRIES];
    logic [NUM_ENTRIES-1:0] rs_valid;

    logic [NUM_ENTRIES-1:0] is_store;
    logic [PTR_WIDTH-1:0] chk_head, chk_tail;
    logic [PTR_WIDTH:0] rs_head, rs_tail;

    logic chk_enqueue, chk_dequeue, rs_enqueue, rs_dequeue;

    assign rs_full = (rs_head[PTR_WIDTH] != rs_tail[PTR_WIDTH]) && (rs_head[PTR_WIDTH-1:0] == rs_tail[PTR_WIDTH-1:0]);
    assign chk_enqueue = rd_iss.valid && rd_iss.funct_unit == RS_TYPE;
    assign chk_dequeue = cm_store | (rs_valid[rs_head[PTR_WIDTH-1:0]] && !is_store[chk_head] && (!rs[rs_head[PTR_WIDTH-1:0]].rs1_use || rs[rs_head[PTR_WIDTH-1:0]].rs1_rdy) && (!rs[rs_head[PTR_WIDTH-1:0]].rs2_use || rs[rs_head[PTR_WIDTH-1:0]].rs2_rdy) && !busy);
    assign rs_enqueue  = rd_iss.valid && rd_iss.inst[6:0] == op_b_load;
    assign rs_dequeue  = rs_valid[rs_head[PTR_WIDTH-1:0]] && !is_store[chk_head] && (!rs[rs_head[PTR_WIDTH-1:0]].rs1_use || rs[rs_head[PTR_WIDTH-1:0]].rs1_rdy) && (!rs[rs_head[PTR_WIDTH-1:0]].rs2_use || rs[rs_head[PTR_WIDTH-1:0]].rs2_rdy) && !busy;

    assign rs1_s = rs_dequeue ? rs[rs_head[PTR_WIDTH-1:0]].rs1_paddr : '0;
    // assign rs1_v_reg = rs_dequeue ? iss_ex.rs1_paddr : '0;

    always_ff @(posedge clk) begin
        if (rst | br_mispred) begin
            chk_head <= '0;
            chk_tail <= '0;
            rs_head  <= '0;
            rs_tail  <= '0;
            rs_valid <= '0;
            is_store <= '0;
            for (integer i = 0; i < NUM_ENTRIES; i++) begin
                rs[i] <= '0;
            end
            iss_ex <= '0;
            rs1_v_reg <= '0;
            dmem_addr_full_ld <= '0;
        end else begin
            if (rs_dequeue) begin
                rs1_v_reg <= rs1_v;
                dmem_addr_full_ld <= unsigned'(rs1_v) + rs[rs_head[PTR_WIDTH-1:0]].imm;
            end
            // enqueue for check queue
            if (chk_enqueue && !chk_dequeue) begin
                if (rd_iss.inst[6:0] == op_b_store) is_store[chk_tail] <= '1;
                else is_store[chk_tail] <= '0;
                chk_tail <= chk_tail + 1'd1;
            end

            // dequeue for check queue
            else if (!chk_enqueue && chk_dequeue) begin
                chk_head <= chk_head + 1'd1;
            end

            // simultaneous enqueue and dequeue for check queue
            else if (chk_enqueue && chk_dequeue) begin
                if (rd_iss.inst[6:0] == op_b_store) is_store[chk_tail] <= '1;
                else is_store[chk_tail] <= '0;
                chk_tail <= chk_tail + 1'd1;
                chk_head <= chk_head + 1'd1;
            end

            // enqueue for rs
            if (rs_enqueue && !rs_dequeue) begin
                rs[rs_tail[PTR_WIDTH-1:0]] <= rd_iss;
                rs_valid[rs_tail[PTR_WIDTH-1:0]] <= '1;
                rs_tail <= rs_tail + 1'd1;
                if (!busy) iss_ex <= '0;
            end

            // dequeue for rs
            else if (!rs_enqueue && rs_dequeue) begin
                rs_head <= rs_head + 1'd1;
                iss_ex <= rs[rs_head[PTR_WIDTH-1:0]];
                rs_valid[rs_head[PTR_WIDTH-1:0]] <= '0;
            end

            // simultaneous enqueue and dequeue for rs
            else if (rs_enqueue && rs_dequeue) begin
                rs[rs_tail[PTR_WIDTH-1:0]] <= rd_iss;
                rs_tail <= rs_tail + 1'd1;
                rs_head <= rs_head + 1'd1;
                iss_ex <= rs[rs_head[PTR_WIDTH-1:0]];
                rs_valid[rs_tail[PTR_WIDTH-1:0]] <= '1;
                rs_valid[rs_head[PTR_WIDTH-1:0]] <= '0;
            end 

            else if (!busy) iss_ex <= '0;

            // rs rdy logic
            if (alu_br_cdb.done && alu_br_cdb.regf_we) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (rs_valid[i]) begin
                        if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == alu_br_cdb.rd_paddr)) rs[i].rs1_rdy <= '1;
                        if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == alu_br_cdb.rd_paddr)) rs[i].rs2_rdy <= '1;
                    end
                end
            end

            if (alu_br_cdb_2.done && alu_br_cdb_2.regf_we) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (rs_valid[i]) begin
                        if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == alu_br_cdb_2.rd_paddr)) rs[i].rs1_rdy <= '1;
                        if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == alu_br_cdb_2.rd_paddr)) rs[i].rs2_rdy <= '1;
                    end
                end
            end

            if (mul_div_cdb.done && mul_div_cdb.regf_we) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (rs_valid[i]) begin
                        if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == mul_div_cdb.rd_paddr)) rs[i].rs1_rdy <= '1;
                        if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == mul_div_cdb.rd_paddr)) rs[i].rs2_rdy <= '1;
                    end
                end
            end

            if (mem_cdb.done && mem_cdb.regf_we) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (rs_valid[i]) begin
                        if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == mem_cdb.rd_paddr)) rs[i].rs1_rdy <= '1;
                        if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == mem_cdb.rd_paddr)) rs[i].rs2_rdy <= '1;
                    end
                end
            end
        end
    end
endmodule