/// C++20 wrapper of `libdynload.h`, shaped after the zig api. Header only, it needs nothing but the
/// library itself to be linked, no C++ standard library either (see `ministd.hh`). It never allocates
/// or throws, everything that can fail returns a `ldl::Result`.
///
/// ```cpp
/// ldl::Pe64::InstanceBuffer instance;
/// auto loader = ldl::Pe64::LoaderFromBuffer::initFromRaw(instance, raw);
/// loader->loaderStart();
/// auto event = loader->loaderEmit();
/// ```

#ifndef LIBDYNLOAD_HH_INCGUARD
#define LIBDYNLOAD_HH_INCGUARD

#include <stddef.h>
#include <stdint.h>

#include "libdynload.h"
#include "ministd.hh"

namespace ldl {

enum class Status : ldl_Status {
    ok       = ldl_Status_ok,
    err      = ldl_Status_err,
    disabled = ldl_Status_disabled,
    invalid  = ldl_Status_invalid,
};

using ministd::Err;
using ministd::Slice;
using ministd::asBytes;

/// The error is never `Status::ok`
template <typename T>
using Result = ministd::Result<T, Status>;

namespace detail {
    inline Result<void> resultFrom(ldl_Status status) noexcept {
        if (status != ldl_Status_ok) {
            return Err { static_cast<Status>(status) };
        }
        return {};
    }
} // namespace detail

struct Version {
    uint32_t major;
    uint32_t minor;
    uint32_t patch;
};

/// Version of the library that is linked, `LDL_META_LIB_VERSION_*` is the one of the headers
inline Result<Version> metaInfoVer() noexcept {
    Version version {};
    if (const auto result = detail::resultFrom(ldl_metaInfoVer(&version.major, &version.minor, &version.patch)); !result) {
        return Err { result.err() };
    }
    return version;
}

/// See `ldl_logCallbackSet`. A lambda without captures converts to `pfn_logger`.
inline Result<void> logCallbackSet(ldl_LoggerFnPtr pfn_logger) noexcept {
    return detail::resultFrom(ldl_logCallbackSet(pfn_logger));
}

namespace Pe64 {

namespace detail {
    using ldl::detail::resultFrom;
} // namespace detail

enum class LoaderEventKind : ldl_loaderPe64FromRawLoaderEventKind {
    none             = ldl_loaderPe64FromRawLoaderEventKind_none,
    set_base_address = ldl_loaderPe64FromRawLoaderEventKind_set_base_address,
    write_dos_header = ldl_loaderPe64FromRawLoaderEventKind_write_dos_header,
    write_nt_headers = ldl_loaderPe64FromRawLoaderEventKind_write_nt_headers,
};

/// Memory for the instance of a loader. Has room to spare for the library to grow, init returns
/// `invalid` if it ever isn't enough. Use `LoaderFromBuffer::instanceSize` to bring an exact one.
struct InstanceBuffer {
    alignas(LDL_INSTANCE_BUFFER_ALIGN) uint8_t buffer[512];

    uint8_t* data() noexcept { return buffer; }
    size_t   size() const noexcept { return sizeof(buffer); }
};

/// Loader of a raw PE32+ (PE64)
class LoaderFromBuffer {
public:
    /// Bytes that the instance buffer of `initFromRaw` needs at least
    static Result<uint32_t> instanceSize() noexcept {
        uint32_t size = 0;
        if (const auto result = detail::resultFrom(ldl_loaderPe64FromRawInit(nullptr, &size, nullptr, 0)); !result) {
            return Err { result.err() };
        }
        return size;
    }

    /// The loader lives in `instance_buffer`, which has to be aligned to `LDL_INSTANCE_BUFFER_ALIGN`.
    /// Neither it nor `raw_pe` is copied, both must outlive the loader and stay where they are.
    static Result<LoaderFromBuffer> initFromRaw(Slice<uint8_t> instance_buffer, Slice<const uint8_t> raw_pe) noexcept {
        if (static_cast<uint64_t>(raw_pe.size()) > UINT32_MAX) {
            return Err { Status::invalid };
        }
        uint32_t instance_size = static_cast<uint64_t>(instance_buffer.size()) > UINT32_MAX ? UINT32_MAX : static_cast<uint32_t>(instance_buffer.size());
        // a null buffer would be taken as a query of the size
        if (instance_buffer.data() == nullptr) {
            return Err { Status::invalid };
        }
        if (const auto result = detail::resultFrom(ldl_loaderPe64FromRawInit(instance_buffer.data(), &instance_size, raw_pe.data(), static_cast<uint32_t>(raw_pe.size()))); !result) {
            return Err { result.err() };
        }
        return LoaderFromBuffer(instance_buffer.data());
    }

    LoaderFromBuffer(LoaderFromBuffer&& other) noexcept : instance(other.instance) {
        other.instance = nullptr;
    }

    LoaderFromBuffer& operator=(LoaderFromBuffer&& other) noexcept {
        if (this != &other) {
            deinit();
            instance       = other.instance;
            other.instance = nullptr;
        }
        return *this;
    }

    ~LoaderFromBuffer() {
        deinit();
    }

    /// Size of the memory necessary to contain the mapped image
    Result<uint64_t> imageSize() const noexcept {
        uint64_t image_size = 0;
        if (const auto result = detail::resultFrom(ldl_loaderPe64FromRawImageSizeGet(instance, &image_size)); !result) {
            return Err { result.err() };
        }
        return image_size;
    }

    /// Initialize the loader state machine, only valid before the first `loaderEmit`
    Result<void> loaderStart() noexcept {
        return detail::resultFrom(ldl_loaderPe64FromRawLoaderStart(instance));
    }

    Result<LoaderEventKind> loaderEmit() noexcept {
        ldl_loaderPe64FromRawLoaderEventKind kind = ldl_loaderPe64FromRawLoaderEventKind_none;
        if (const auto result = detail::resultFrom(ldl_loaderPe64FromRawLoaderEmit(instance, &kind)); !result) {
            return Err { result.err() };
        }
        return static_cast<LoaderEventKind>(kind);
    }

    /// The instance for use with the C api, null if the loader was moved from
    void* handle() const noexcept {
        return instance;
    }

private:
    explicit LoaderFromBuffer(void* instance) noexcept : instance(instance) {}

    void deinit() noexcept {
        if (instance != nullptr) {
            ldl_loaderPe64FromRawDeinit(instance);
        }
    }

    void* instance;
};

} // namespace Pe64
} // namespace ldl

#endif // #ifndef LIBDYNLOAD_HH_INCGUARD
