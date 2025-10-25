    longint timeout;
    initial begin
        $value$plusargs("TIMEOUT_ECE411=%d", timeout);
    end

    //--------------------------------------------------------------------------
    // *** NEW ***  Branch-accuracy counters
    //--------------------------------------------------------------------------
    longint unsigned br_committed ;
    longint unsigned br_mispredict;

    //—Replace these three wires with whatever comes out of your CPU top—————
    logic commit_valid;        // 1-bit “this cycle retires an instruction”
    logic commit_is_branch;    // 1-bit “that instruction is a branch”
    logic commit_mispred;      // 1-bit “and it was mis-predicted”

    mem_itf_banked mem_itf(.*);
    dram_w_burst_frfcfs_controller mem(.itf(mem_itf));
    // random_tb random_tb(.itf(mem_itf));

    mon_itf #(.CHANNELS(8)) mon_itf(.*);
    monitor #(.CHANNELS(8)) monitor(.itf(mon_itf));

    cpu dut(
        .clk            (clk),
        .rst            (rst),

        .bmem_addr  (mem_itf.addr  ),
        .bmem_read  (mem_itf.read  ),
        .bmem_write (mem_itf.write ),
        .bmem_wdata (mem_itf.wdata ),
        .bmem_ready (mem_itf.ready ),
        .bmem_raddr (mem_itf.raddr ),
        .bmem_rdata (mem_itf.rdata ),
        .bmem_rvalid(mem_itf.rvalid),
        // --------------------------------------------------------------
        // *** NEW ***  expose the commit signals so the TB can see them
        // --------------------------------------------------------------
        .commit_valid_tb     (commit_valid),     
        .commit_is_branch_tb (commit_is_branch), 
        .commit_mispred_tb   (commit_mispred)
    );

    `include "rvfi_reference.svh"

    //--------------------------------------------------------------------------
    // *** NEW ***  Count branches and mis-predictions
    //--------------------------------------------------------------------------
    always_ff @(posedge clk) begin
        if (rst) begin
            br_committed  <= '0;
            br_mispredict <= '0;
        end
        else if (commit_valid && commit_is_branch) begin
            br_committed  <= br_committed + commit_is_branch;
            br_mispredict <= br_mispredict + commit_mispred;
        end
    end


    always @(posedge clk) begin
        if (mon_itf.halt) begin
            $finish;
        end
        if (timeout == 0) begin
            $error("TB Error: Timed out");
            $fatal;
        end
        if (mem_itf.error != 0 || mon_itf.error != 0) begin
            $fatal;
        end
        timeout <= timeout - 1;
    end

    //--------------------------------------------------------------------------
    // *** NEW ***  Final report printed when the simulation ends
    //--------------------------------------------------------------------------
    final begin
        real acc;

        if (br_committed == 0) begin
            $display("\nNo branches committed – cannot compute accuracy.");
        end else begin
            acc = 100.0 * (1.0 - real'(br_mispredict) / real'(br_committed));
            $display("\n================ Branch-Predictor Report ================");
            $display("Branches committed     : %0d", br_committed);
            $display("Branch mis-predictions : %0d", br_mispredict);
            $display("Accuracy               : %0.2f%%", acc);
            $display("=========================================================\n");
        end
    end