#include <cstdio>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <vector>

#include <libdynload/libdynload.hh>

int main(int, char** argv) {
    std::ifstream file(std::filesystem::path(argv[0]).replace_filename("dynlib.dll"), std::ios::binary);
    const std::vector<char> raw { std::istreambuf_iterator<char>(file), {} };
    if (raw.empty()) {
        std::fprintf(stderr, "failed to read dynlib.dll\n");
        return 1;
    }

    ldl::Pe64::InstanceBuffer instance;
    auto loader = ldl::Pe64::LoaderFromBuffer::initFromRaw(instance, ldl::asBytes(raw));
    if (!loader) {
        std::fprintf(stderr, "failed to init the loader. status='%d'\n", static_cast<int>(loader.err()));
        return 1;
    }

    const auto image_size = loader->imageSize();
    if (!image_size || !loader->loaderStart() || !loader->loaderEmit()) {
        std::fprintf(stderr, "failed to start the loader\n");
        return 1;
    }
    std::printf("image_size='%llu'\n", static_cast<unsigned long long>(*image_size));
    return 0;
}
