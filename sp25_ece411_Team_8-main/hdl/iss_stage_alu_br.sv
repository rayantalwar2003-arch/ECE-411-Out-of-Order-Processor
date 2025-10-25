module iss_stage_alu_br
import types::*;
#(
    parameter NUM_ENTRIES = 20,
    parameter funct_unit_t RS_TYPE = alu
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
    // input  logic       busy,
    // input  logic       busy_2,

    output rd_iss_ex_t iss_ex,
    output rd_iss_ex_t iss_ex_2,
    
    // cdb(wb)
    input  cdb_reg_t   alu_br_cdb,
    input  cdb_reg_t   alu_br_cdb_2,
    input  cdb_reg_t   mul_div_cdb,
    input  cdb_reg_t   mem_cdb  
);

    rd_iss_ex_t rs[NUM_ENTRIES];
    logic [NUM_ENTRIES-1:0] valid;
    // logic both_busy;

    // assign both_busy = busy & busy_2;

    assign rs_full = &valid;

    logic [$clog2(NUM_ENTRIES)-1:0] selected_idx, selected_idx_2;
    logic found_valid, found_valid_2;

    // logic [63:0] oldest_order;

    always_comb begin
        found_valid  = '0;
        found_valid_2 = '0;
        selected_idx = '0;
        selected_idx_2 = '0;

        // oldest_order = '1;

        for (integer i = 0; i < (NUM_ENTRIES/2); i++) begin
            if (valid[2*i] && (!rs[2*i].rs1_use || rs[2*i].rs1_rdy) && (!rs[2*i].rs2_use || rs[2*i].rs2_rdy)) begin
                // if (rs[i].order < oldest_order) begin
                //     oldest_order = rs[i].order;
                selected_idx = $clog2(NUM_ENTRIES)'($unsigned(2*i));
                found_valid = '1;
                break;
                // end
            end
            
        end

        for (integer i = 0; i < (NUM_ENTRIES/2); i++) begin
            if (valid[2*i+1] && (!rs[2*i+1].rs1_use || rs[2*i+1].rs1_rdy) && (!rs[2*i+1].rs2_use || rs[2*i+1].rs2_rdy)) begin
                // if (rs[i].order < oldest_order) begin
                //     oldest_order = rs[i].order;
                selected_idx_2 = $clog2(NUM_ENTRIES)'($unsigned(2*i+1));
                found_valid_2 = '1;
                break;
                // end
            end  
        end

    end

    always_ff @(posedge clk) begin
        if (rst | br_mispred) begin
            valid <= '0;
            iss_ex <= '0;
            iss_ex_2 <= '0;
        end else begin
            if (rd_iss.valid && (rd_iss.funct_unit == RS_TYPE | rd_iss.funct_unit == br)) begin
                for (integer i = NUM_ENTRIES - 1; i >= 0; i--) begin
                    if (!valid[i]) begin
                        rs[i] <= rd_iss;
                        valid[i] <= '1;
                        break;
                    end
                end
            end


            if(found_valid ) begin 
                valid[selected_idx] <= '0;
                iss_ex <= rs[selected_idx];
            end
            else iss_ex <= '0;
            if(found_valid_2 ) begin
                valid[selected_idx_2] <= '0;
                iss_ex_2 <= rs[selected_idx_2];
            end
            else iss_ex_2 <= '0;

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