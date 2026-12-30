/// The few vocabulary types `libdynload.hh` needs, so that it works without a C++ standard library.
/// Requires C++20 and only the `stddef.h` and `stdint.h` that come with the compiler. Nothing in here
/// allocates or throws.

#ifndef LIBDYNLOAD_MINISTD_HH_INCGUARD
#define LIBDYNLOAD_MINISTD_HH_INCGUARD

#include <stddef.h>
#include <stdint.h>

namespace ldl::ministd::detail {
    struct Placement {};
} // namespace ldl::ministd::detail

// tagged so it can't collide with the placement new of `<new>`
inline void* operator new(size_t, void* at, ldl::ministd::detail::Placement) noexcept { return at; }
inline void operator delete(void*, void*, ldl::ministd::detail::Placement) noexcept {}

namespace ldl::ministd {

namespace detail {
    template <typename A, typename B> inline constexpr bool IS_SAME       = false;
    template <typename A>             inline constexpr bool IS_SAME<A, A> = true;

    template <typename T> struct RemoveReference      { using Type = T; };
    template <typename T> struct RemoveReference<T&>  { using Type = T; };
    template <typename T> struct RemoveReference<T&&> { using Type = T; };

    template <typename T>
    constexpr typename RemoveReference<T>::Type&& move(T&& value) noexcept {
        return static_cast<typename RemoveReference<T>::Type&&>(value);
    }

    constexpr size_t maxOf(size_t first) noexcept {
        return first;
    }

    template <typename... Rest>
    constexpr size_t maxOf(size_t first, size_t second, Rest... rest) noexcept {
        return maxOf(first > second ? first : second, rest...);
    }
} // namespace detail

//--- Slice ----------------------------------------------------------------------------------------

/// Pointer and length, doesn't own what it points to. Converts from anything with a matching `data()`
/// and `size()` (`std::vector`, `std::span`), and `std::span` converts from it.
template <typename T>
class Slice {
public:
    constexpr Slice() noexcept = default;
    constexpr Slice(T* ptr, size_t len) noexcept : ptr(ptr), len(len) {}

    template <size_t array_len>
    constexpr Slice(T (&array)[array_len]) noexcept : ptr(array), len(array_len) {}

    template <typename Container>
    requires requires (Container&& container, T*& to_ptr, size_t& to_len) {
        to_ptr = container.data();
        to_len = container.size();
    }
    constexpr Slice(Container&& container) noexcept : ptr(container.data()), len(container.size()) {}

    constexpr T*     data()  const noexcept { return ptr; }
    constexpr size_t size()  const noexcept { return len; }
    constexpr bool   empty() const noexcept { return len == 0; }
    constexpr T*     begin() const noexcept { return ptr; }
    constexpr T*     end()   const noexcept { return ptr + len; }

    /// Not bounds checked
    constexpr T& operator[](size_t index) const noexcept { return ptr[index]; }

    /// `sub_len` elements starting at `index`, not bounds checked
    constexpr Slice slice(size_t index, size_t sub_len) const noexcept { return { ptr + index, sub_len }; }

private:
    T*     ptr = nullptr;
    size_t len = 0;
};

/// The bytes of a container of any element type
template <typename Container>
Slice<const uint8_t> asBytes(const Container& container) noexcept {
    return { reinterpret_cast<const uint8_t*>(container.data()), container.size() * sizeof(*container.data()) };
}

//--- Result ---------------------------------------------------------------------------------------

/// Makes the error state of a `Result`, `return Err { Status::invalid };`
template <typename E>
struct Err {
    E error;
};

template <typename E>
Err(E) -> Err<E>;

/// Either a value (ok) or the reason there is none (err). Accessing the one it doesn't hold is
/// undefined, check it first.
template <typename T, typename E>
class [[nodiscard]] Result {
    static_assert(__is_trivially_copyable(E), "the error of a Result has to be trivially copyable");

public:
    constexpr Result(T value) noexcept : val_ok(detail::move(value)), has_ok(true) {}
    constexpr Result(Err<E> err) noexcept : val_err(err.error), has_ok(false) {}

    Result(Result&& other) noexcept {
        constructFrom(other);
    }

    Result& operator=(Result&& other) noexcept {
        if (this != &other) {
            destruct();
            constructFrom(other);
        }
        return *this;
    }

    ~Result() {
        destruct();
    }

    constexpr bool hasOk()  const noexcept { return has_ok; }
    constexpr bool hasErr() const noexcept { return !has_ok; }
    constexpr explicit operator bool() const noexcept { return has_ok; }

    constexpr T&       ok()       noexcept { return val_ok; }
    constexpr const T& ok() const noexcept { return val_ok; }
    constexpr E        err() const noexcept { return val_err; }

    constexpr T&       operator*()        noexcept { return val_ok; }
    constexpr const T& operator*()  const noexcept { return val_ok; }
    constexpr T*       operator->()       noexcept { return &val_ok; }
    constexpr const T* operator->() const noexcept { return &val_ok; }

private:
    void constructFrom(Result& other) noexcept {
        has_ok = other.has_ok;
        if (has_ok) {
            ::new (static_cast<void*>(&val_ok), detail::Placement {}) T(detail::move(other.val_ok));
        } else {
            ::new (static_cast<void*>(&val_err), detail::Placement {}) E(other.val_err);
        }
    }

    void destruct() noexcept {
        if (has_ok) {
            val_ok.~T();
        }
    }

    union {
        T val_ok;
        E val_err;
    };
    bool has_ok;
};

template <typename E>
class [[nodiscard]] Result<void, E> {
public:
    constexpr Result() noexcept : val_err(), has_ok(true) {}
    constexpr Result(Err<E> err) noexcept : val_err(err.error), has_ok(false) {}

    constexpr bool hasOk()  const noexcept { return has_ok; }
    constexpr bool hasErr() const noexcept { return !has_ok; }
    constexpr explicit operator bool() const noexcept { return has_ok; }

    constexpr E err() const noexcept { return val_err; }

private:
    E    val_err;
    bool has_ok;
};

//--- Union ----------------------------------------------------------------------------------------

/// Tagged union of trivially copyable types, see `match`
template <typename... Ts>
class Union {
    static_assert((__is_trivially_copyable(Ts) && ...), "every type of a Union has to be trivially copyable");

public:
    template <typename T>
    requires (detail::IS_SAME<T, Ts> || ...)
    Union(T value) noexcept : tag(tagOf<T>()) {
        ::new (static_cast<void*>(storage), detail::Placement {}) T(value);
    }

    template <typename T>
    requires (detail::IS_SAME<T, Ts> || ...)
    bool is() const noexcept {
        return tag == tagOf<T>();
    }

    /// Null if it holds something else
    template <typename T>
    requires (detail::IS_SAME<T, Ts> || ...)
    const T* getIf() const noexcept {
        return is<T>() ? reinterpret_cast<const T*>(storage) : nullptr;
    }

private:
    template <typename T>
    static constexpr size_t tagOf() noexcept {
        size_t index = 0;
        (void)((detail::IS_SAME<T, Ts> || (++index, false)) || ...);
        return index;
    }

    alignas(Ts...) unsigned char storage[detail::maxOf(sizeof(Ts)...)];
    size_t tag;
};

namespace detail {
    inline constexpr size_t HANDLER_NONE = static_cast<size_t>(-1);

    /// Index of the first handler that can be called with a `const T&`. The ones after it aren't
    /// looked at, checking a `const auto&` handler against a type it isn't for can fail to compile.
    template <typename T, size_t index, typename Fn, typename... Rest>
    consteval size_t handlerFind() {
        if constexpr (requires (Fn& fn, const T& value) { fn(value); }) {
            return index;
        } else if constexpr (sizeof...(Rest) != 0) {
            return handlerFind<T, index + 1, Rest...>();
        } else {
            return HANDLER_NONE;
        }
    }

    template <size_t index, typename T, typename Fn, typename... Rest>
    constexpr decltype(auto) handlerCall(const T& value, Fn& fn, Rest&... rest) {
        if constexpr (index == 0) {
            return fn(value);
        } else {
            return handlerCall<index - 1>(value, rest...);
        }
    }

    template <typename... Ts>
    struct Matcher {
        template <typename... Fns>
        static consteval bool isExhaustive() {
            return ((handlerFind<Ts, 0, Fns...>() != HANDLER_NONE) && ...);
        }

        template <typename... Fns>
        static consteval bool isEveryHandlerReached() {
            bool reached[sizeof...(Fns)] = {};
            ((reached[handlerFind<Ts, 0, Fns...>()] = true), ...);
            for (const bool is_reached : reached) {
                if (!is_reached) {
                    return false;
                }
            }
            return true;
        }

        template <typename T, typename... Rest, typename... Fns>
        static constexpr decltype(auto) call(const Union<Ts...>& from, Fns&... fns) {
            constexpr size_t index = handlerFind<T, 0, Fns...>();
            if constexpr (sizeof...(Rest) == 0) {
                return handlerCall<index>(*from.template getIf<T>(), fns...);
            } else {
                using Return = decltype(handlerCall<index>(*from.template getIf<T>(), fns...));
                static_assert(IS_SAME<Return, decltype(call<Rest...>(from, fns...))>, "every handler of a match has to return the same type");
                if (const T* const value = from.template getIf<T>()) {
                    return handlerCall<index>(*value, fns...);
                }
                return call<Rest...>(from, fns...);
            }
        }

        template <typename... Fns>
        static constexpr decltype(auto) start(const Union<Ts...>& from, Fns&... fns) {
            return call<Ts...>(from, fns...);
        }
    };
} // namespace detail

/// Call the first handler that takes what `from` holds, like a zig `switch` on a tagged union. Not
/// handling every type, or having a handler that is never reached, is a compile error. So a handler
/// for a base or a `const auto&` goes after the more specific ones, whichever they leave is its.
template <typename... Ts, typename... Fns>
constexpr decltype(auto) match(const Union<Ts...>& from, Fns&&... fns) {
    using Matcher = detail::Matcher<Ts...>;
    constexpr bool is_exhaustive = Matcher::template isExhaustive<Fns...>();
    static_assert(is_exhaustive, "match doesn't handle every type of the Union");
    if constexpr (is_exhaustive) {
        static_assert(Matcher::template isEveryHandlerReached<Fns...>(), "match has a handler that is never reached, the ones before it take everything it could");
        return Matcher::start(from, fns...);
    }
}

} // namespace ldl::ministd

#endif // #ifndef LIBDYNLOAD_MINISTD_HH_INCGUARD
