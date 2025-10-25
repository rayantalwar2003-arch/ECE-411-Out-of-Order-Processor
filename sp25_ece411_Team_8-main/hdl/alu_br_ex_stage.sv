module alu_br_ex_stage
import types::*;
(
    // iss
    input  rd_iss_ex_t  iss_ex,
    // output logic        busy,

    //commit
    input logic br_mispred,

    // prf
    input  logic [31:0] rs1_v, rs2_v,

    output logic [6:0]  rs1_s, rs2_s,

    // wb
    output ex_wb_t      ex_wb
);
    logic   [31:0]  a;
    logic   [31:0]  b;
    logic           compare_result;

    logic signed   [31:0] as;
    logic signed   [31:0] bs;
    logic unsigned [31:0] au;
    logic unsigned [31:0] bu;

    assign as =   signed'(a);
    assign bs =   signed'(b);
    assign au = unsigned'(a);
    assign bu = unsigned'(b);

    logic [6:0]  opcode;
    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [4:0]  rd_addr;

    assign opcode      = iss_ex.inst[6:0];
    assign funct3      = iss_ex.inst[14:12];
    assign funct7      = iss_ex.inst[31:25];
    assign rd_addr     = iss_ex.inst[11:7];

    always_comb begin
        ex_wb    = '0;
        rs1_s  = '0;
        rs2_s  = '0;

        // busy     = '0;
        a = '0;
        b = '0;
        compare_result = '0;

        if (iss_ex.valid & ~br_mispred) begin
            // busy = '1;

            ex_wb.pc         = iss_ex.pc;
            ex_wb.inst       = iss_ex.inst;
            ex_wb.order      = iss_ex.order;
            ex_wb.valid      = iss_ex.valid;
            ex_wb.imm        = iss_ex.imm;
            ex_wb.regf_we    = iss_ex.regf_we;
            ex_wb.rs1_use    = iss_ex.rs1_use;
            ex_wb.rs2_use    = iss_ex.rs2_use;
            ex_wb.rs1_paddr  = iss_ex.rs1_paddr;
            ex_wb.rs2_paddr  = iss_ex.rs2_paddr;
            ex_wb.rob_addr   = iss_ex.rob_addr;     
            ex_wb.rd_paddr   = iss_ex.rd_paddr;
            ex_wb.pht_index_out = iss_ex.pht_index_out;
            ex_wb.pht_ctr_out   =  iss_ex.pht_ctr_out;

            rs1_s  = iss_ex.rs1_paddr;
            rs2_s  = iss_ex.rs2_paddr;

            if (iss_ex.rs1_use) begin
                a = rs1_v;
                ex_wb.rs1_rdata  = rs1_v;   
            end
            else a = iss_ex.pc;

            if (iss_ex.rs2_use) begin
                b = rs2_v;
                ex_wb.rs2_rdata  = rs2_v;
            end
            else b = iss_ex.imm;

            if(opcode == op_b_lui) ex_wb.rd_data = iss_ex.imm;
            else if (opcode == op_b_auipc) ex_wb.rd_data = au + bu;
            else if (opcode == op_b_br) begin
                unique case (funct3)
                    branch_f3_beq:  compare_result =  (a == b);
                    branch_f3_bne:  compare_result =  (a != b);
                    branch_f3_blt:  compare_result =  $signed(a) < $signed(b);
                    branch_f3_bge:  compare_result =  $signed(a) >= $signed(b);
                    branch_f3_bltu: compare_result =   a < b;
                    branch_f3_bgeu: compare_result =   a >= b;
                    default: compare_result = 1'b0;
                endcase

                ex_wb.br_mispred = (iss_ex.br_pred == compare_result) ? '0   : 1'b1;   //if prediction right misprediction is 0 otherwise itis true
                ex_wb.br_result  = compare_result;
                ex_wb.br_dest    = (compare_result != iss_ex.br_pred) ? (iss_ex.br_pred ? (iss_ex.pc + 32'd4): (iss_ex.pc + iss_ex.imm)) : '0;
            end
            else if (opcode == op_b_jal) begin
                ex_wb.rd_data = iss_ex.pc + 4'd4;
                ex_wb.br_dest = iss_ex.pc + iss_ex.imm;
                // br_mispred    = 1'b0;
                ex_wb.br_mispred = '0;
                ex_wb.br_result  = 1'b1;
            end
            else if (opcode == op_b_jalr) begin
                ex_wb.rd_data = iss_ex.pc + 4'd4;
                ex_wb.br_dest = (a + iss_ex.imm) & ~32'h1;
                ex_wb.br_mispred = '1;
                ex_wb.br_result  = 1'b1;
            end
            else begin
                unique case (funct3)
                    arith_f3_add  : begin
                        if (funct7[5] && opcode == op_b_reg) ex_wb.rd_data = au -   bu;
                        else ex_wb.rd_data = au +   bu;
                    end
                    arith_f3_sll  : ex_wb.rd_data = au <<  bu[4:0];
                    arith_f3_slt  : ex_wb.rd_data = {31'd0, (as <  bs)};
                    arith_f3_sltu : ex_wb.rd_data = {31'd0, (au <  bu)};
                    arith_f3_xor  : ex_wb.rd_data = au ^   bu;
                    arith_f3_sr   : begin
                        if (funct7[5]) ex_wb.rd_data = unsigned'(as >>> bu[4:0]);
                        else ex_wb.rd_data = au >>  bu[4:0];
                    end
                    arith_f3_or   : ex_wb.rd_data = au |   bu;
                    arith_f3_and  : ex_wb.rd_data = au &   bu;
                endcase
            end
        end
    end
endmodule