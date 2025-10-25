module ld_ex_stage
import types::*;
(
    // iss
    input  rd_iss_ex_t  iss_ex,
    output logic        busy,

    //commit
    input logic br_mispred,

    // prf
    input  logic [31:0] rs1_v,

    // output logic [5:0]  rs1_s,

    // wb
    output ex_wb_t      ex_wb,

    output logic [31:0] dmem_addr,
    input  logic        dmem_resp,
    input  logic [31:0] dmem_rdata,
    output logic [3:0]  dmem_rmask,

    input  logic [31:0] dmem_addr_full
);
    logic [6:0]  opcode;
    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [4:0]  rd_addr;

    // logic [31:0] dmem_addr_full;
    logic [3:0]  dmem_rmask_reg;

    assign dmem_addr   = {dmem_addr_full[31:2], 2'd0};
    assign dmem_rmask  = dmem_rmask_reg;

    assign opcode      = iss_ex.inst[6:0];
    assign funct3      = iss_ex.inst[14:12];
    assign funct7      = iss_ex.inst[31:25];
    assign rd_addr     = iss_ex.inst[11:7];
    // assign dmem_addr_full = unsigned'(rs1_v) + iss_ex.imm;

    always_comb begin
        ex_wb = '0;
        // rs1_s = '0;

        busy = '0;

        // dmem_addr_full  = '0;
        dmem_rmask_reg = '0;

        if (iss_ex.valid & ~br_mispred) begin
            busy = '1;

            ex_wb.pc         = iss_ex.pc;
            ex_wb.inst       = iss_ex.inst;
            ex_wb.order      = iss_ex.order;
            ex_wb.imm        = iss_ex.imm;
            ex_wb.regf_we    = iss_ex.regf_we;
            ex_wb.rs1_use    = iss_ex.rs1_use;
            ex_wb.rs2_use    = iss_ex.rs2_use;
            ex_wb.rs1_paddr  = iss_ex.rs1_paddr;
            ex_wb.rs2_paddr  = iss_ex.rs2_paddr;
            ex_wb.rob_addr   = iss_ex.rob_addr;     
            ex_wb.rd_paddr   = iss_ex.rd_paddr;

            // rs1_s = iss_ex.rs1_paddr;

            // dmem_addr_full = unsigned'(rs1_v) + iss_ex.imm;
            ex_wb.rs1_rdata = rs1_v;
            ex_wb.mem_addr = {dmem_addr_full[31:2], 2'd0};

            unique case (funct3)
                load_f3_lb, load_f3_lbu : dmem_rmask_reg = 4'b0001 << dmem_addr_full[1:0];
                load_f3_lh, load_f3_lhu : dmem_rmask_reg = 4'b0011 << dmem_addr_full[1:0];
                load_f3_lw              : dmem_rmask_reg = 4'b1111;
                default                 : dmem_rmask_reg = '0;
            endcase

            ex_wb.mem_rmask = dmem_rmask_reg;

            if (dmem_resp) begin
                unique case (funct3)
                    load_f3_lb : ex_wb.rd_data = {{24{dmem_rdata[7 +8 *dmem_addr_full[1:0]]}}, dmem_rdata[8 *dmem_addr_full[1:0] +: 8 ]};
                    load_f3_lbu: ex_wb.rd_data = {{24{1'b0}}                                      , dmem_rdata[8 *dmem_addr_full[1:0] +: 8 ]};
                    load_f3_lh : ex_wb.rd_data = {{16{dmem_rdata[15+16*dmem_addr_full[1]  ]}}, dmem_rdata[16*dmem_addr_full[1]   +: 16]};
                    load_f3_lhu: ex_wb.rd_data = {{16{1'b0}}                                      , dmem_rdata[16*dmem_addr_full[1]   +: 16]};
                    load_f3_lw : ex_wb.rd_data = dmem_rdata;
                    default    : ex_wb.rd_data = '0;
                endcase

                ex_wb.valid     = iss_ex.valid;
                busy = '0;
                ex_wb.mem_rdata = dmem_rdata;
            end
        end
    end
endmodule