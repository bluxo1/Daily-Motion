#![no_std]

// Linker smoke and portable differential execution on Windows without the SDK.
// This artifact is built by rustc and has no Rattle proof claims.
include!("../src/kernel.rt");
include!("portable_bench.rs");

#[panic_handler]
fn panic(_: &core::panic::PanicInfo<'_>) -> ! {
    loop {
        core::hint::spin_loop();
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn dm_gate(receipt: u8, retired: u8, expected: u64, current: u64) -> u8 {
    gate(receipt, retired != 0, expected, current)
}

#[unsafe(no_mangle)]
pub extern "C" fn dm_cursor(current: u64, next: u64) -> u8 {
    cursor_step(current, next)
}

#[unsafe(no_mangle)]
pub extern "C" fn dm_reps(reps: u16, increment: u8) -> u16 {
    rep_step(reps, increment != 0)
}

#[unsafe(no_mangle)]
pub extern "C" fn dm_benchmark(count: u32) -> u64 {
    benchmark(u64::from(count))
}
