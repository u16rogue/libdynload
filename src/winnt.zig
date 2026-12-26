//! PE image structs that zig's std already provides, gathered in one place.
//! Only image (PE32 / PE32+) relevant declarations, COFF object and archive ones are left out.
//!
//! `std.os.windows.IMAGE_TLS_DIRECTORY` and `std.os.windows.RUNTIME_FUNCTION` are left out on
//! purpose, their layout follows the host (`usize`, `native_arch`) instead of the image.

const coff = @import("std").coff;

pub const ImageNtHeaders64 = extern struct {
    signature: [pe_signature.len]u8,     // DWORD Signature;
    file_header: Header,                 // IMAGE_FILE_HEADER FileHeader;
    optional_header: OptionalHeaderPe64, // IMAGE_OPTIONAL_HEADER64 OptionalHeader;
    data_directory: [IMAGE_NUMBEROF_DIRECTORY_ENTRIES]ImageDataDirectory, // IMAGE_OPTIONAL_HEADER64::IMAGE_DATA_DIRECTORY OptionalHeader.DataDirectory;

    comptime { if (@sizeOf(ImageNtHeaders64) != 264) @compileError("ImageNtHeaders64 must be 264 bytes"); }
};

// Signatures

pub const pe_signature      = coff.pe_signature;
pub const pe_pointer_offset = coff.pe_pointer_offset;

// DOS header

pub const ImageDosHeader = extern struct {
    e_magic: [2]u8,    // WORD e_magic;
    e_cblp: u16,       // WORD e_cblp;
    e_cp: u16,         // WORD e_cp;
    e_crlc: u16,       // WORD e_crlc;
    e_cparhdr: u16,    // WORD e_cparhdr;
    e_minalloc: u16,   // WORD e_minalloc;
    e_maxalloc: u16,   // WORD e_maxalloc;
    e_ss: u16,         // WORD e_ss;
    e_sp: u16,         // WORD e_sp;
    e_csum: u16,       // WORD e_csum;
    e_ip: u16,         // WORD e_ip;
    e_cs: u16,         // WORD e_cs;
    e_lfarlc: u16,     // WORD e_lfarlc;
    e_ovno: u16,       // WORD e_ovno;
    e_res: [4]u16,     // WORD e_res[4];
    e_oemid: u16,      // WORD e_oemid;
    e_oeminfo: u16,    // WORD e_oeminfo;
    e_res2: [10]u16,   // WORD e_res2[10];
    e_lfanew: i32,     // LONG e_lfanew;
    comptime { if (@sizeOf(ImageDosHeader) != 64) @compileError("ImageDosHeader must be 64 bytes"); }
    comptime { if (@offsetOf(ImageDosHeader, "e_lfanew") != pe_pointer_offset) @compileError("ImageDosHeader.e_lfanew must be at pe_pointer_offset"); }
};

// File header

pub const Header  = coff.Header;
pub const MACHINE = coff.IMAGE.FILE.MACHINE;

// Optional header

pub const OptionalHeader     = coff.OptionalHeader;
pub const OptionalHeaderPe32 = coff.OptionalHeader.PE32;
pub const OptionalHeaderPe64 = coff.OptionalHeader.@"PE32+";
pub const Subsystem          = coff.Subsystem;
pub const DllFlags           = coff.DllFlags;

pub const IMAGE_NT_OPTIONAL_HDR32_MAGIC = coff.IMAGE_NT_OPTIONAL_HDR32_MAGIC;
pub const IMAGE_NT_OPTIONAL_HDR64_MAGIC = coff.IMAGE_NT_OPTIONAL_HDR64_MAGIC;

// Data directories

pub const ImageDataDirectory               = coff.ImageDataDirectory;
pub const DIRECTORY_ENTRY                  = coff.IMAGE.DIRECTORY_ENTRY;
pub const IMAGE_NUMBEROF_DIRECTORY_ENTRIES = coff.IMAGE_NUMBEROF_DIRECTORY_ENTRIES;

// Section table

pub const SectionHeader = coff.SectionHeader;

// Export directory

pub const ExportDirectoryTable        = coff.ExportDirectoryTable;
pub const ExportAddressTableEntry     = coff.ExportAddressTableEntry;
pub const ExportNamePointerTableEntry = coff.ExportNamePointerTableEntry;
pub const ExportOrdinalTableEntry     = coff.ExportOrdinalTableEntry;

// Import directory

pub const ImportDirectoryEntry       = coff.ImportDirectoryEntry;
pub const ImportLookupTableEntry     = coff.ImportLookupTableEntry;
pub const ImportLookupTableEntryPe32 = coff.ImportLookupTableEntry(.PE32);
pub const ImportLookupTableEntryPe64 = coff.ImportLookupTableEntry(.@"PE32+");
pub const ImportHintNameEntry        = coff.ImportHintNameEntry;

// Base relocations

pub const BaseRelocationDirectoryEntry = coff.BaseRelocationDirectoryEntry;
pub const BaseRelocation               = coff.BaseRelocation;
pub const BaseRelocationType           = coff.BaseRelocationType;

// TLS directory

pub const TlsDirectoryEntry     = coff.TlsDirectoryEntry;
pub const TlsDirectoryEntryPe32 = coff.TlsDirectoryEntry(.PE32);
pub const TlsDirectoryEntryPe64 = coff.TlsDirectoryEntry(.@"PE32+");

// Debug directory

pub const DebugDirectoryEntry = coff.DebugDirectoryEntry;
pub const DebugType           = coff.DebugType;
