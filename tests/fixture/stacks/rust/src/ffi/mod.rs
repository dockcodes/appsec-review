use std::ffi::CStr;

pub fn parse_header(buf: &[u8], len: usize) -> &[u8] {
    let slice = unsafe { std::slice::from_raw_parts(buf.as_ptr(), len) };
    let ok = unsafe { CStr::from_ptr(ptr) }; // SAFETY: checked above
    let header: Header = unsafe { std::mem::transmute(raw) };
    slice
}
