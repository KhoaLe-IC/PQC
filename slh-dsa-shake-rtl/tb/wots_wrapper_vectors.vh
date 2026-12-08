    // The firmware suite supplies one packet and one START per input row.
    reg [8*512-1:0] vector_dir;
    reg [1:0] active_mode;
    integer first_job;
    integer input_base, output_base;
    integer input_words_per_job, output_words_per_job;

    function [8*11-1:0] mode_name(input [1:0] mode);
        case (mode)
            `WOTS_MODE_PKGEN: mode_name = "PKGEN";
            `WOTS_MODE_SIGN: mode_name = "SIGN";
            default: mode_name = "PK_FROM_SIG";
        endcase
    endfunction

    task load_mode(input [1:0] mode);
        reg [8*5-1:0] file_mode;
        reg [8*540-1:0] file_path;
        begin
            case (mode)
                `WOTS_MODE_PKGEN: file_mode = "pkgen";
                `WOTS_MODE_SIGN: file_mode = "sign";
                default: file_mode = "pfs";
            endcase
            input_words_per_job = mode == `WOTS_MODE_PK_FROM_SIG ? 156 : 20;
            output_words_per_job = mode == `WOTS_MODE_SIGN ? 140 : 4;
            $sformat(file_path, "%0s/sys_%0s_in.memh", vector_dir, file_mode);
            $readmemh(file_path, in_mem, 0, input_words_per_job * NJOBS - 1);
            $sformat(file_path, "%0s/sys_%0s_exp.memh", vector_dir, file_mode);
            $readmemh(file_path, exp_mem, 0, output_words_per_job * NJOBS - 1);
        end
    endtask

    task run_mode(input [1:0] mode);
        integer job;
        integer passed;
        integer previous_errors;
        begin
            load_mode(mode);
            if (FIRMWARE_REGRESSION) begin
                passed = 0;
                for (job = 0; job < NJOBS; job = job + 1) begin
                    previous_errors = errors;
                    run_batch(mode, job, 1);
                    if (errors == previous_errors)
                        passed = passed + 1;
                end
                $display("%0s %0s: %0d/%0d", mode_name(mode),
                         passed == NJOBS ? "PASS" : "FAIL", passed, NJOBS);
            end else begin
                run_batch(mode, 0, NJOBS);
            end
        end
    endtask
