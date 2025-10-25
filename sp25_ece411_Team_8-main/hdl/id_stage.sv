module id_stage 
import types::*;
(
    input  if_id_t       if_id,
    input  logic         br_mispred,
    output logic         jal,
    output logic  [31:0] jal_imm,
    // output logic         br_s,
    // output logic  [31:0] br_imm,
    output id_rd_t       id_rd
);

    logic [6:0]  opcode;
    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [4:0]  rd_addr;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [31:0] i_imm;
    logic [31:0] s_imm;
    logic [31:0] b_imm;
    logic [31:0] u_imm;
    logic [31:0] j_imm;

    assign opcode      = if_id.inst[6:0];
    assign funct3      = if_id.inst[14:12];
    assign funct7      = if_id.inst[31:25];
    assign rd_addr     = if_id.inst[11:7];
    assign rs1_addr    = if_id.inst[19:15];
    assign rs2_addr    = if_id.inst[24:20];

    always_comb begin
        id_rd = '0;
        jal = '0;
        jal_imm = '0;
        // br_s = '0;
        // br_imm  = '0;

        if(if_id.valid & ~br_mispred) begin
            id_rd.pc   = if_id.pc;
            id_rd.inst = if_id.inst;
            id_rd.order = if_id.order;
            id_rd.pht_index_out = if_id.pht_index_out;
            id_rd.pht_ctr_out   = if_id.pht_ctr_out;
            id_rd.br_pred = if_id.br_pred;
            i_imm  = {{20{if_id.inst[31]}}, if_id.inst[31:20]};
            s_imm  = {{20{if_id.inst[31]}}, if_id.inst[31:25], if_id.inst[11:7]};
            b_imm  = {{19{if_id.inst[31]}}, if_id.inst[31], if_id.inst[7], if_id.inst[30:25], if_id.inst[11:8], 1'b0};
            u_imm  = {if_id.inst[31:12], 12'h000};
            j_imm  = {{11{if_id.inst[31]}}, if_id.inst[31], if_id.inst[19:12], if_id.inst[20], if_id.inst[30:21], 1'b0};

            case (opcode)
                op_b_lui: begin
                    id_rd.imm = u_imm;
                    id_rd.regf_we    = 1'b1;
                    id_rd.funct_unit = alu;
                    id_rd.valid = '1;
                end
                op_b_auipc: begin
                    id_rd.imm = u_imm;
                    id_rd.regf_we    = 1'b1;
                    id_rd.funct_unit = alu;
                    id_rd.valid = '1;
                end
                op_b_imm: begin
                    id_rd.imm = i_imm;
                    id_rd.regf_we = '1;
                    id_rd.rs1_use = '1;
                    id_rd.funct_unit = alu;
                    id_rd.valid = '1;
                end
                op_b_reg: begin
                    id_rd.regf_we = '1;
                    case(funct7)
                        base: id_rd.funct_unit = alu;
                        variant: id_rd.funct_unit = alu;
                        rv32m: begin
                            if(funct3[2]) begin
                                id_rd.funct_unit = div;
                            end
                            else begin
                                id_rd.funct_unit = mul;
                            end
                        end
                    endcase
                    id_rd.rs1_use = '1;
                    id_rd.rs2_use = '1;
                    id_rd.valid = '1;
                end
                op_b_load: begin
                    id_rd.regf_we = '1;
                    id_rd.rs1_use = '1;
                    id_rd.imm = i_imm;
                    id_rd.funct_unit = mem;
                    id_rd.valid = '1;
                end
                op_b_store: begin
                    id_rd.rs1_use = '1;
                    id_rd.rs2_use = '1;
                    id_rd.imm = s_imm;
                    id_rd.funct_unit = mem;
                    id_rd.valid = '1;
                end
                op_b_jal: begin
                    id_rd.imm = j_imm;
                    id_rd.regf_we    = 1'b1;
                    id_rd.funct_unit = br;
                    id_rd.valid = '1;
                    jal_imm = id_rd.imm;
                    jal = '1;
                end
                op_b_jalr: begin
                    id_rd.imm = i_imm;
                    id_rd.regf_we = '1;
                    id_rd.funct_unit = br;
                    id_rd.rs1_use = '1;
                    id_rd.valid = '1;
                end
                op_b_br: begin
                    id_rd.imm = b_imm;
                    id_rd.rs1_use = '1;
                    id_rd.rs2_use = '1;
                    id_rd.funct_unit = br;
                    id_rd.valid =  '1;

                    //for fetch - gshare
                    // br_s         =  '1;
                    // br_imm     = id_rd.imm;
                end
            endcase
        end
    end
endmodule