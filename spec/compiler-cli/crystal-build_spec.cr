require "./spec_helper"

describe "`crystal build`" do
  it "builds hello world with empty prelude" do
    with_temp_executable "hello-world" do |output_path|
      fixture = fixture_path("empty-hello-world.cr")

      # Build the program
      crystal("build", "--prelude=empty", "-o", output_path, fixture)
        .should(be_success)

      File::Info.executable?(output_path).should be_true

      # Run the built program
      Process.capture_result(output_path)
        .should(be_success)
        .output.should(eq("hello world\n"))
    end
  end

  it "builds hello world in release mode" do
    with_temp_executable "hello-world-release" do |output_path|
      fixture = fixture_path("hello-world.cr")

      crystal("build", "--release", "-o", output_path, fixture)
        .should(be_success)

      File::Info.executable?(output_path).should be_true

      Process.capture_result(output_path)
        .should(be_success)
        .output.should(eq("hello world\n"))
    end
  end

  it "syntax error" do
    crystal("build", fixture_path("syntax-error.cr.txt"))
      .should(be_failure(1))
      .error.should(contain("Error: Unterminated string literal"))
  end

  it "semantic error" do
    crystal("build", fixture_path("semantic-error.cr"))
      .should(be_failure(1))
      .error.should(contain("Error: undefined method 'frobulate' for Int32"))
  end

  it "cross-compiles with explicit output filename" do
    with_tempfile "hello-world.o" do |output_path|
      fixture = fixture_path("empty-hello-world.cr")

      crystal("build", "--prelude=empty", "--cross-compile", "-o", output_path, fixture)
        .should(be_success)

      File.exists?(output_path).should be_true
      File::Info.executable?(output_path).should be_false
    end
  end

  it "reports nonzero codegen timings when cross-compiling" do
    with_tempfile "cross_codegen_stats.o" do |output_path|
      fixture = fixture_path("empty-hello-world.cr")
      result = crystal("build", "--prelude=empty", "--cross-compile", "--stats", "-o", output_path, fixture)
      result.should(be_success)
      result.output.should match(/ - [\d:.]*[1-9][\d:.]* _main\r?$/)
    end
  end

  it "reports timings for multiple modules with parallel codegen" do
    with_tempfile "codegen_stats.cr", "codegen_cache" do |source, cache|
      File.write source, <<-CRYSTAL
        struct Foo
          def value
            1
          end
        end

        Foo.new.value
        CRYSTAL

      with_temp_executable "codegen_stats" do |output_path|
        result = crystal("build", "--prelude=empty", "--stats", "--threads=2", "-o", output_path, source,
          env: {"CRYSTAL_CACHE_DIR" => cache})
        result.should(be_success)
        result.output.should contain("Top 10 slowest modules:")
        result.output.should match(/ - [\d:.]*[1-9][\d:.]* _main \(_main[^)]*\.bc\)/)
        result.output.should match(/ - [\d:.]*[1-9][\d:.]* Foo /)
      end
    end
  end
end
