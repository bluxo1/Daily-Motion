fn benchmark(count: u64) -> u64 {
    let mut checksum = 0_u64;
    for i in 0..count {
        let i = core::hint::black_box(i);
        let revision = i % 1021;
        checksum += u64::from(gate(
            (i & 3) as u8,
            i % 5 == 0,
            revision,
            revision + u64::from(i % 7 == 0),
        ));
    }
    checksum
}
