module regfile
import types::*;
(
    input  logic        clk,
    input  logic        rst,
    input  logic        free_rf,

    input  logic [7:0]  prf_head,
    input  logic        arf_ld, 
    input  cdb_reg_t    alu_br_cdb, mul_div_cdb, mem_cdb, alu_br_cdb_2,

    input  logic        br_mispred,
    input  logic [31:0] rat_rdy, rrat_rdy,
    input logic  [6:0] rrat_paddr [31:0],

    input  logic  [4:0] cm_addr,
    input  logic  [6:0] cm_paddr,

    input  logic [6:0]  rs1_s_0, rs2_s_0,
    input  logic [6:0]  rs1_s_1, rs2_s_1,
    // input  logic [6:0]  rs1_s_2, rs2_s_2,
    input  logic [6:0]  rs1_s_3, rs2_s_3,
    input  logic [6:0]  rs1_s_4, rs2_s_4, rs1_s_5,
    input  logic [6:0]  rs1_chk, rs2_chk,
    output logic        rs1_valid, rs2_valid,

    output logic [31:0] rs1_v_0, rs2_v_0,
    output logic [31:0] rs1_v_1, rs2_v_1,
    // output logic [31:0] rs1_v_2, rs2_v_2,
    output logic [31:0] rs1_v_3, rs2_v_3,
    output logic [31:0] rs1_v_4, rs2_v_4, rs1_v_5
);

    logic [31:0] data  [96];
    logic        valid [96];
    logic [31:0] compare_result;

    always_ff @(posedge clk) begin
        if (rst) begin
            for (integer i = 0; i < 96; i++) begin
                data[i] <= '0;
                valid[i] <= '0;
            end
        end 
        else if (br_mispred) begin
            for (integer i = 32; i< 96; i++) begin
                valid[i] <= '0;
            end
            for (integer i = 0; i<32; i++) begin
                if(compare_result[i] & (5'($unsigned(i)) != cm_addr)) data[i] <= data[rrat_paddr[i]];
            end
            data[{2'b00,cm_addr}] <= data[cm_paddr];
        end
        else begin
            if (alu_br_cdb.regf_we) begin
                data[alu_br_cdb.rd_paddr] <= alu_br_cdb.rd_data;
                valid[alu_br_cdb.rd_paddr] <= '1;
            end

            if (alu_br_cdb_2.regf_we) begin
                data[alu_br_cdb_2.rd_paddr] <= alu_br_cdb_2.rd_data;
                valid[alu_br_cdb_2.rd_paddr] <= '1;
            end

            if (mul_div_cdb.regf_we) begin
                data[mul_div_cdb.rd_paddr] <= mul_div_cdb.rd_data;
                valid[mul_div_cdb.rd_paddr] <= '1;
            end

            if (mem_cdb.regf_we) begin
                data[mem_cdb.rd_paddr] <= mem_cdb.rd_data;
                valid[mem_cdb.rd_paddr] <= '1;
            end

            if(free_rf) valid[prf_head[6:0]] <= '0;
           
            if (arf_ld) data[{1'b0, cm_addr}] <= data[cm_paddr];
        end
    end

    always_comb begin
        rs1_v_0 = (rs1_s_0 == '0) ? '0 : data[rs1_s_0];
        rs2_v_0 = (rs2_s_0 == '0) ? '0 : data[rs2_s_0];
        rs1_v_1 = (rs1_s_1 == '0) ? '0 : data[rs1_s_1];
        rs2_v_1 = (rs2_s_1 == '0) ? '0 : data[rs2_s_1];
        // rs1_v_2 = (rs1_s_2 == '0) ? '0 : data[rs1_s_2];
        // rs2_v_2 = (rs2_s_2 == '0) ? '0 : data[rs2_s_2];
        rs1_v_3 = (rs1_s_3 == '0) ? '0 : data[rs1_s_3];
        rs2_v_3 = (rs2_s_3 == '0) ? '0 : data[rs2_s_3];
        rs1_v_4 = (rs1_s_4 == '0) ? '0 : data[rs1_s_4];
        rs2_v_4 = (rs2_s_4 == '0) ? '0 : data[rs2_s_4];
        rs1_v_5 = (rs1_s_5 == '0) ? '0 : data[rs1_s_5];
        compare_result = '0;
        
        if(free_rf) begin
            if (rs1_chk == prf_head[6:0]) rs1_valid = '0;
            if (rs2_chk == prf_head[6:0]) rs2_valid = '0;

            rs1_valid = valid[rs1_chk];
            rs2_valid = valid[rs2_chk];
        end else begin
            rs1_valid = valid[rs1_chk];
            rs2_valid = valid[rs2_chk];
        end

        // if(br_mispred) begin
        compare_result = (~rat_rdy) & rrat_rdy;
        // end
    end

endmodule : regfile