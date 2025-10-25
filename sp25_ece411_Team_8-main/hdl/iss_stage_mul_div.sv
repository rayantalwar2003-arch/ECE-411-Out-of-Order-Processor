module iss_stage_mul_div
import types::*;
#(
    parameter NUM_ENTRIES = 4,
    parameter funct_unit_t RS_TYPE = mul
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
    input  logic       busy_mul,
    input  logic       busy_div,

    output rd_iss_ex_t iss_ex_mul,
    output rd_iss_ex_t iss_ex_div,
    
    // cdb(wb)
    input  cdb_reg_t   alu_br_cdb,
    input  cdb_reg_t   alu_br_cdb_2,
    // input  cdb_reg_t   mul_cdb,
    input  cdb_reg_t   mul_div_cdb,
    input  cdb_reg_t   mem_cdb    
);

    rd_iss_ex_t rs[NUM_ENTRIES];
    logic [NUM_ENTRIES-1:0] valid;
    logic busy;
    assign busy = busy_mul | busy_div;
    

    assign rs_full = &valid;

    logic [$clog2(NUM_ENTRIES)-1:0] selected_idx;
    logic found_valid;

    // logic [63:0] oldest_order;

    always_comb begin
        found_valid  = '0;
        selected_idx = '0;

        // oldest_order = '1;

        for (integer i = 0; i < NUM_ENTRIES; i++) begin
            if (valid[i] && (!rs[i].rs1_use || rs[i].rs1_rdy) && (!rs[i].rs2_use || rs[i].rs2_rdy)) begin
                // if (rs[i].order < oldest_order) begin
                //     oldest_order = rs[i].order;
                selected_idx = $clog2(NUM_ENTRIES)'($unsigned(i));
                found_valid = '1;
                break;
                // end
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst | br_mispred) begin
            valid <= '0;
            iss_ex_mul <= '0;
            iss_ex_div <= '0;
        end else begin
            if (rd_iss.valid && (rd_iss.funct_unit == mul | rd_iss.funct_unit == div)) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (!valid[i]) begin
                        rs[i] <= rd_iss;
                        valid[i] <= '1;
                        break;
                    end
                end
            end

            if (found_valid && !busy) begin
                valid[selected_idx] <= '0;
                if(rs[selected_idx].funct_unit == mul) begin
                    iss_ex_mul <= rs[selected_idx];
                    iss_ex_div <= '0;
                end
                else begin
                    iss_ex_div <= rs[selected_idx];
                    iss_ex_mul <= '0;
                end
            end else begin
                iss_ex_mul <= '0;
                iss_ex_div <= '0;
            end

            if (alu_br_cdb.done && alu_br_cdb.regf_we) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (valid[i]) begin
                        if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == alu_br_cdb.rd_paddr)) rs[i].rs1_rdy <= '1;
                        if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == alu_br_cdb.rd_paddr)) rs[i].rs2_rdy <= '1;
                    end
                end
            end
            if (alu_br_cdb_2.done && alu_br_cdb_2.regf_we) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (valid[i]) begin
                        if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == alu_br_cdb_2.rd_paddr)) rs[i].rs1_rdy <= '1;
                        if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == alu_br_cdb_2.rd_paddr)) rs[i].rs2_rdy <= '1;
                    end
                end
            end

            if (mul_div_cdb.done && mul_div_cdb.regf_we) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (valid[i]) begin
                        if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == mul_div_cdb.rd_paddr)) rs[i].rs1_rdy <= '1;
                        if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == mul_div_cdb.rd_paddr)) rs[i].rs2_rdy <= '1;
                    end
                end
            end

            // if (div_cdb.done && div_cdb.regf_we) begin
            //     for (integer i = 0; i < NUM_ENTRIES; i++) begin
            //         if (valid[i]) begin
            //             if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == div_cdb.rd_paddr)) rs[i].rs1_rdy <= '1;
            //             if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == div_cdb.rd_paddr)) rs[i].rs2_rdy <= '1;
            //         end
            //     end
            // end

            if (mem_cdb.done && mem_cdb.regf_we) begin
                for (integer i = 0; i < NUM_ENTRIES; i++) begin
                    if (valid[i]) begin
                        if (rs[i].rs1_use && !rs[i].rs1_rdy && (rs[i].rs1_paddr == mem_cdb.rd_paddr)) rs[i].rs1_rdy <= '1;
                        if (rs[i].rs2_use && !rs[i].rs2_rdy && (rs[i].rs2_paddr == mem_cdb.rd_paddr)) rs[i].rs2_rdy <= '1;
                    end
                end
            end
        end
    end

endmodule