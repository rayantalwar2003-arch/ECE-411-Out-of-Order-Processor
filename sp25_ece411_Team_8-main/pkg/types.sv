package types;

    typedef enum logic [6:0] {
        op_b_lui       = 7'b0110111, // load upper immediate (U type)
        op_b_auipc     = 7'b0010111, // add upper immediate PC (U type)
        op_b_jal       = 7'b1101111, // jump and link (J type)
        op_b_jalr      = 7'b1100111, // jump and link register (I type)
        op_b_br        = 7'b1100011, // branch (B type)
        op_b_load      = 7'b0000011, // load (I type)
        op_b_store     = 7'b0100011, // store (S type)
        op_b_imm       = 7'b0010011, // arith ops with register/immediate operands (I type)
        op_b_reg       = 7'b0110011  // arith ops with register operands (R type)
    } rv32i_opcode;

    typedef enum logic [2:0] {
        arith_f3_add   = 3'b000, // check logic 30 for sub if op_reg op
        arith_f3_sll   = 3'b001,
        arith_f3_slt   = 3'b010,
        arith_f3_sltu  = 3'b011,
        arith_f3_xor   = 3'b100,
        arith_f3_sr    = 3'b101, // check logic 30 for logical/arithmetic
        arith_f3_or    = 3'b110,
        arith_f3_and   = 3'b111
    } arith_f3_t;

    typedef enum logic [2:0] {
        rv32m_f3_mul    = 3'b000,
        rv32m_f3_mulh   = 3'b001,
        rv32m_f3_mulhsu = 3'b010,
        rv32m_f3_mulhu  = 3'b011,
        rv32m_f3_div    = 3'b100,
        rv32m_f3_divu   = 3'b101,
        rv32m_f3_rem    = 3'b110,
        rv32m_f3_remu   = 3'b111
    } rv32m_f3_t;

    typedef enum logic [2:0] {
        load_f3_lb     = 3'b000,
        load_f3_lh     = 3'b001,
        load_f3_lw     = 3'b010,
        load_f3_lbu    = 3'b100,
        load_f3_lhu    = 3'b101
    } load_f3_t;

    typedef enum logic [2:0] {
        store_f3_sb    = 3'b000,
        store_f3_sh    = 3'b001,
        store_f3_sw    = 3'b010
    } store_f3_t;

    typedef enum logic [2:0] {
        branch_f3_beq  = 3'b000,
        branch_f3_bne  = 3'b001,
        branch_f3_blt  = 3'b100,
        branch_f3_bge  = 3'b101,
        branch_f3_bltu = 3'b110,
        branch_f3_bgeu = 3'b111
    } branch_f3_t;

    typedef enum logic [2:0] {
        alu_op_add     = 3'b000,
        alu_op_sll     = 3'b001,
        alu_op_sra     = 3'b010,
        alu_op_sub     = 3'b011,
        alu_op_xor     = 3'b100,
        alu_op_srl     = 3'b101,
        alu_op_or      = 3'b110,
        alu_op_and     = 3'b111
    } alu_ops;

    typedef enum logic [6:0] {
        base           = 7'b0000000,
        variant        = 7'b0100000,
        rv32m          = 7'b0000001
    } funct7_t;

    typedef union packed {
        logic [31:0] word;

        struct packed {
            logic [11:0] i_imm;
            logic [4:0]  rs1;
            logic [2:0]  funct3;
            logic [4:0]  rd;
            rv32i_opcode opcode;
        } i_type;

        struct packed {
            logic [6:0]  funct7;
            logic [4:0]  rs2;
            logic [4:0]  rs1;
            logic [2:0]  funct3;
            logic [4:0]  rd;
            rv32i_opcode opcode;
        } r_type;

        struct packed {
            logic [11:5] imm_s_top;
            logic [4:0]  rs2;
            logic [4:0]  rs1;
            logic [2:0]  funct3;
            logic [4:0]  imm_s_bot;
            rv32i_opcode opcode;
        } s_type;

        struct packed {
	        logic [6:0]  imm_b_top;
            logic [4:0]  rs2;
            logic [4:0]  rs1;
            logic [2:0]  funct3;
	        logic [4:0]  imm_b_bot;
            rv32i_opcode opcode;
        } b_type;
        
        struct packed {
            logic [31:12] imm;
            logic [4:0]   rd;
            rv32i_opcode  opcode;
        } j_type;

    } instr_t;

    // Below is new
    
    typedef struct packed {
        logic        valid;
        logic [63:0] order;
        logic [31:0] inst;
        logic [4:0]  rs1_addr;
        logic [4:0]  rs2_addr;
        logic [31:0] rs1_rdata;
        logic [31:0] rs2_rdata;
        logic        regf_we;
        logic [4:0]  rd_addr;
        logic [31:0] rd_wdata;
        logic [31:0] pc_rdata;
        logic [31:0] pc_wdata;
        logic [31:0] mem_addr;
        logic [3:0]  mem_rmask;
        logic [3:0]  mem_wmask;
        logic [31:0] mem_rdata;
        logic [31:0] mem_wdata;
        //For Branch Predictor Testing
        logic        is_branch;
        logic        br_mispred;
    } rvfi_mon_t;

    typedef enum logic [2:0] {
        alu,
        mem,
        br,
        mul,
        div
    } funct_unit_t;

    typedef struct packed {
        logic        done;
        logic [31:0] inst;
        logic [6:0]  rd_paddr;
        logic [4:0]  rd_addr;
        logic [31:0] rd_data;

        // for mem ops
        logic [6:0]  rs1_paddr;
        logic [6:0]  rs2_paddr;

        rvfi_mon_t   rvfi_reg;
        logic        br_mispred;
        logic        br_result;
        logic [63:0] order;
        logic [31:0] br_dest;
        logic [5:0]  pht_index_out;
        logic  [1:0] pht_ctr_out;
    } rob_reg_t;
  
    typedef struct packed {
        logic [31:0] pc;
        logic [31:0] inst;
        logic [63:0] order;
        logic        valid;
        logic [5:0]  pht_index_out;
        logic  [1:0] pht_ctr_out;
        logic        br_pred;
    } if_id_t;

    typedef struct packed {
        logic [31:0] pc;
        logic [31:0] inst;
        logic [63:0] order;
        logic        valid;
        logic [5:0]  pht_index_out;
        logic  [1:0] pht_ctr_out;
        logic        br_pred;
        funct_unit_t funct_unit;
        logic [31:0] imm;
        logic        rs1_use;
        logic        rs2_use;
        logic        regf_we;
    } id_rd_t;

    typedef struct packed {
        logic [31:0] pc;
        logic [31:0] inst;
        logic [63:0] order;
        logic        valid;
        funct_unit_t funct_unit;
        logic [31:0] imm;
        logic        rs1_use;
        logic        rs2_use;
        logic        regf_we;
        logic [5:0]  pht_index_out;
        logic  [1:0] pht_ctr_out;
        logic        br_pred;
        logic [6:0]  rs1_paddr;
        logic [6:0]  rs2_paddr;
        logic        rs1_rdy;
        logic        rs2_rdy;
        logic [4:0]  rob_addr;
        logic [6:0]  rd_paddr;
    } rd_iss_ex_t;

    typedef struct packed {
        logic [31:0] pc;
        logic [31:0] inst;
        logic [63:0] order;
        logic        valid;
        logic [31:0] imm;
        logic        rs1_use;
        logic        rs2_use;
        logic        regf_we;
        logic        br_mispred;
        logic        br_result;
        logic  [5:0] pht_index_out;
        logic  [1:0] pht_ctr_out;
        logic [6:0]  rs1_paddr;
        logic [6:0]  rs2_paddr;
        logic [4:0]  rob_addr;
        logic [6:0]  rd_paddr;

        logic [31:0] rd_data;
        logic [31:0] br_dest;
        logic [31:0] rs1_rdata;
        logic [31:0] rs2_rdata;

        logic [31:0] mem_addr;
        logic [3:0]  mem_rmask;
        logic [31:0] mem_rdata;
    } ex_wb_t;

    typedef struct packed {
        logic        done;
        logic        regf_we;
        logic [4:0]  rob_addr;
        logic [31:0] rd_data;
        logic [6:0]  rd_paddr;
        logic [4:0]  rd_addr;
        logic  [5:0] pht_index_out;
        logic  [1:0] pht_ctr_out;

        rvfi_mon_t   rvfi_reg;
        logic        br_mispred;
        logic        br_result;
        logic [31:0] br_dest;
    } cdb_reg_t;

    typedef enum logic [3:0] {
        alu_add     = 4'b0000,
        alu_sll     = 4'b0001,
        alu_sra     = 4'b0010,
        alu_sub     = 4'b0011,
        alu_xor     = 4'b0100,
        alu_srl     = 4'b0101,
        alu_or      = 4'b0110,
        alu_and     = 4'b0111,
        alu_blt     = 4'b1100,
        alu_bltu    = 4'b1110
    } alu_op_t;

    typedef enum logic [1:0] { 
        S_IDLE      = 2'b00,
        S_TAG_CHECK = 2'b01,
        S_WRITEBACK = 2'b10,
        S_ALLOCATE  = 2'b11
    } state_t;

    typedef enum logic [1:0] { 
        S_A_IDLE   = 2'b00,
        S_RBURST = 2'b01,
        S_WBURST = 2'b10,
        S_RESP   = 2'b11
    } adapter_state_t;

endpackage