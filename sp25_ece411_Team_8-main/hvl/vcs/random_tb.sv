module random_tb
import types::*;
(
    mem_itf_banked.mem itf  //memory bus interface
);

    `include "random_inst.svh"
    RandInst gen1 = new();
    RandInst gen2 = new();
    RandInst gen3 = new();
    RandInst gen4 = new();
    RandInst gen5 = new();
    RandInst gen6 = new();
    RandInst gen7 = new();
    RandInst gen8 = new();

    function automatic bit [4:0] safe_rd (bit [4:0] raw);
        return (raw == 5'd0) ? 5'd1 : raw;
    endfunction

    initial begin
        $display("Random TB: simulation started.");
    end

    task init_register_state();
        for (int i = 0; i < 8; ++i) begin  // skip x0
            @(posedge itf.clk iff itf.read);

            if (i % 2 == 0) begin
                // lui
                gen1.randomize() with {
                    instr.i_type.opcode == op_b_lui;
                    instr.i_type.rd  == safe_rd(5'(i[2:1] * 8));
                };

                gen2.randomize() with {
                    instr.i_type.opcode == op_b_lui;
                    instr.i_type.rd  == safe_rd(5'(i[2:1] * 8 + 1));
                };

                gen3.randomize() with {
                    instr.i_type.opcode == op_b_lui;
                    instr.i_type.rd  == safe_rd(5'(i[2:1] * 8 + 2));
                };

                gen4.randomize() with {
                    instr.i_type.opcode == op_b_lui;
                    instr.i_type.rd  == safe_rd(5'(i[2:1] * 8 + 3));
                };

                gen5.randomize() with {
                    instr.i_type.opcode == op_b_lui;
                    instr.i_type.rd  == safe_rd(5'(i[2:1] * 8 + 4));
                };

                gen6.randomize() with {
                    instr.i_type.opcode == op_b_lui;
                    instr.i_type.rd  == safe_rd(5'(i[2:1] * 8 + 5));
                };

                gen7.randomize() with {
                    instr.i_type.opcode == op_b_lui;
                    instr.i_type.rd  == safe_rd(5'(i[2:1] * 8 + 6));
                };

                gen8.randomize() with {
                    instr.i_type.opcode == op_b_lui;
                    instr.i_type.rd  == safe_rd(5'(i[2:1] * 8 + 7));
                };
            end else begin
                // add
                gen1.randomize() with {
                    instr.i_type.opcode == op_b_imm;         // ADDI
                    instr.i_type.rs1 == 5'(i[2:1] * 8);
                    instr.i_type.rd  == 5'(i[2:1] * 8);
                    instr.i_type.funct3 == arith_f3_add;
                };

                gen2.randomize() with {
                    instr.i_type.opcode == op_b_imm;         // ADDI
                    instr.i_type.rs1 == 5'(i[2:1] * 8 + 1);
                    instr.i_type.rd  == 5'(i[2:1] * 8 + 1);
                    instr.i_type.funct3 == arith_f3_add;
                };

                gen3.randomize() with {
                    instr.i_type.opcode == op_b_imm;         // ADDI
                    instr.i_type.rs1 == 5'(i[2:1] * 8 + 2);
                    instr.i_type.rd  == 5'(i[2:1] * 8 + 2);
                    instr.i_type.funct3 == arith_f3_add;
                };

                gen4.randomize() with {
                    instr.i_type.opcode == op_b_imm;         // ADDI
                    instr.i_type.rs1 == 5'(i[2:1] * 8 + 3);
                    instr.i_type.rd  == 5'(i[2:1] * 8 + 3);
                    instr.i_type.funct3 == arith_f3_add;
                };

                gen5.randomize() with {
                    instr.i_type.opcode == op_b_imm;         // ADDI
                    instr.i_type.rs1 == 5'(i[2:1] * 8 + 4);
                    instr.i_type.rd  == 5'(i[2:1] * 8 + 4);
                    instr.i_type.funct3 == arith_f3_add;
                };

                gen6.randomize() with {
                    instr.i_type.opcode == op_b_imm;         // ADDI
                    instr.i_type.rs1 == 5'(i[2:1] * 8 + 5);
                    instr.i_type.rd  == 5'(i[2:1] * 8 + 5);
                    instr.i_type.funct3 == arith_f3_add;
                };

                gen7.randomize() with {
                    instr.i_type.opcode == op_b_imm;         // ADDI
                    instr.i_type.rs1 == 5'(i[2:1] * 8 + 6);
                    instr.i_type.rd  == 5'(i[2:1] * 8 + 6);
                    instr.i_type.funct3 == arith_f3_add;
                };

                gen8.randomize() with {
                    instr.i_type.opcode == op_b_imm;         // ADDI
                    instr.i_type.rs1 == 5'(i[2:1] * 8 + 7);
                    instr.i_type.rd  == 5'(i[2:1] * 8 + 7);
                    instr.i_type.funct3 == arith_f3_add;
                };
            end

            itf.rdata <= {gen2.instr.word, gen1.instr.word};
            itf.rvalid <= 1'b1;
            itf.raddr  <= itf.addr;

            @(posedge itf.clk);
            itf.rdata <= {gen4.instr.word, gen3.instr.word};

            @(posedge itf.clk);
            itf.rdata <= {gen6.instr.word, gen5.instr.word};

            @(posedge itf.clk);
            itf.rdata <= {gen8.instr.word, gen7.instr.word};

            @(posedge itf.clk);
            itf.rvalid  <= 1'b0;
            itf.rdata   <= 'x;
            itf.raddr   <= 'x;
        end
    endtask

    task run_random_instrs();
        repeat (2000) begin
            @(posedge itf.clk iff itf.read);

            if (|itf.read) begin
                gen1.randomize() with { instr.word[11:7] != 5'h0; };
                gen2.randomize() with { instr.word[11:7] != 5'h0; };
                itf.rdata <= {gen2.instr.word, gen1.instr.word};
            end

            itf.rvalid  <= 1'b1;
            itf.raddr   <= itf.addr;

            @(posedge itf.clk);

            if (|itf.read) begin
                gen1.randomize()with { instr.word[11:7] != 5'h0; };
                gen2.randomize()with { instr.word[11:7] != 5'h0; };
                itf.rdata <= {gen2.instr.word, gen1.instr.word};
            end

            @(posedge itf.clk);

            if (|itf.read) begin
                gen1.randomize()with { instr.word[11:7] != 5'h0; };
                gen2.randomize()with { instr.word[11:7] != 5'h0; };
                itf.rdata <= {gen2.instr.word, gen1.instr.word};
            end

            @(posedge itf.clk);

            if (|itf.read) begin
                gen1.randomize()with { instr.word[11:7] != 5'h0; };
                gen2.randomize()with { instr.word[11:7] != 5'h0; };
                itf.rdata <= {gen2.instr.word, gen1.instr.word};
            end

            @(posedge itf.clk);

            itf.rvalid <= 1'b0;
            itf.rdata  <= 'x;
            itf.raddr  <= 'x;

        end
    endtask : run_random_instrs

    //safety checks

    always @(posedge itf.clk iff !itf.rst) begin
        if($isunknown(itf.read) || $isunknown(itf.write))begin
            $error("Memory error: read/write contains x");
            itf.error <= 1'b1;
        end

        if((|itf.read)&&(|itf.write)) begin
            $error("Error: simultaneous read and write");
        end

        if((|itf.read) || (|itf.write)) begin
            if($isunknown(itf.addr))begin
            $error("Error: memory addr");
            end
        end
        if((itf.addr[0]) != 1'b0) begin
            $error("address not 16 bit alginerd");
            itf.error <= 1'b1;
        end
        
    end
    
    //check tests

    initial begin
        itf.ready   <= 1'b1;
        itf.rvalid  <= 1'b0;
        itf.rdata <= 'x;
        itf.raddr   <= 'x;

        @(posedge itf.clk iff itf.rst == 1'b0);
        init_register_state();

        run_random_instrs();

        $display("Random testbench done ggs!");
        $finish;
    end

endmodule : random_tb