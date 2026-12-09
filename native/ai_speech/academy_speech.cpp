#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <sherpa-onnx/c-api/c-api.h>
#include <whisper.h>

using namespace godot;

class AcademySpeech : public RefCounted {
    GDCLASS(AcademySpeech, RefCounted)

    whisper_context *recognizer = nullptr;
    const SherpaOnnxOfflineTts *voice = nullptr;
    std::atomic<int> generation{0};

    struct Cancellation {
        const std::atomic<int> &current;
        int submitted;

        bool cancelled() const { return current.load() != submitted; }
    };

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("initialize", "whisper_model", "voice_model", "lexicon", "tokens"), &AcademySpeech::initialize);
        ClassDB::bind_method(D_METHOD("recognize", "samples", "job"), &AcademySpeech::recognize);
        ClassDB::bind_method(D_METHOD("generate", "sentence", "speed", "job"), &AcademySpeech::generate);
        ClassDB::bind_method(D_METHOD("cancel"), &AcademySpeech::cancel);
    }

public:
    ~AcademySpeech() override {
        if (recognizer) whisper_free(recognizer);
        if (voice) SherpaOnnxDestroyOfflineTts(voice);
    }

    int cancel() { return ++generation; }

    int initialize(const PackedByteArray &model, const String &file, const String &lexicon, const String &tokens) {
        if (!recognizer && !model.is_empty()) {
            // Neither inference library writes student utterances to the game log.
            whisper_log_set([](ggml_log_level, const char *, void *) {}, nullptr);
            auto params = whisper_context_default_params();
            params.use_gpu = false;
            recognizer = whisper_init_from_buffer_with_params(
                const_cast<uint8_t *>(model.ptr()), static_cast<size_t>(model.size()), params);
        }
        if (!voice && !file.is_empty() && !lexicon.is_empty() && !tokens.is_empty()) {
            const auto model_path = file.utf8();
            const auto lexicon_path = lexicon.utf8();
            const auto token_path = tokens.utf8();
            SherpaOnnxOfflineTtsConfig config{};
            config.model.vits.model = model_path.get_data();
            config.model.vits.lexicon = lexicon_path.get_data();
            config.model.vits.tokens = token_path.get_data();
            config.model.vits.noise_scale = 0.5f;
            config.model.vits.noise_scale_w = 0.333f;
            config.model.vits.length_scale = 1.0f;
            config.model.num_threads = 2;
            config.model.provider = "cpu";
            config.max_num_sentences = 1;
            voice = SherpaOnnxCreateOfflineTts(&config);
        }
        return (recognizer ? 1 : 0) | (voice ? 2 : 0);
    }

    String recognize(const PackedFloat32Array &samples, int job) {
        Cancellation state{generation, job};
        if (!recognizer || samples.is_empty() || samples.size() > 15 * 16000 || state.cancelled()) return {};
        auto p = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
        p.n_threads = 2;
        p.language = "en";
        p.no_context = true;
        p.no_timestamps = true;
        p.print_progress = false;
        p.print_special = false;
        p.print_realtime = false;
        p.print_timestamps = false;
        p.suppress_blank = true;
        p.abort_callback = [](void *opaque) { return static_cast<Cancellation *>(opaque)->cancelled(); };
        p.abort_callback_user_data = &state;
        if (whisper_full(recognizer, p, samples.ptr(), static_cast<int>(samples.size())) || state.cancelled()) return {};
        String text;
        for (int i = 0; i < whisper_full_n_segments(recognizer); ++i) {
            text += String::utf8(whisper_full_get_segment_text(recognizer, i));
        }
        return text.strip_edges();
    }

    Dictionary generate(const String &text, float speed, int job) {
        Cancellation state{generation, job};
        if (!voice || text.is_empty() || text.length() > 300 || state.cancelled()) return {};
        SherpaOnnxGenerationConfig config{};
        config.speed = speed;
        config.silence_scale = 0.2f;
        config.sid = 0;
        const auto line = text.utf8();
        auto *audio = SherpaOnnxOfflineTtsGenerateWithConfig(voice, line.get_data(), &config, nullptr, nullptr);
        Dictionary data;
        if (audio && audio->n > 0 && audio->sample_rate > 0 && !state.cancelled()) {
            PackedByteArray pcm;
            pcm.resize(audio->n * 2);
            auto *dst = pcm.ptrw();
            for (int i = 0; i < audio->n; ++i) {
                const float sample = audio->samples[i];
                const auto value = static_cast<uint16_t>(static_cast<int16_t>(
                    std::lround(std::clamp(std::isfinite(sample) ? sample : 0.0f, -1.0f, 1.0f) * 32767.0f)));
                dst[i*2] = value & 255;
                dst[i*2+1] = value >> 8;
            }
            data["pcm"] = pcm;
            data["rate"] = audio->sample_rate;
            data["seconds"] = static_cast<double>(audio->n) / audio->sample_rate;
        }
        if (audio) SherpaOnnxDestroyOfflineTtsGeneratedAudio(audio);
        return data;
    }
};

static void init_speech(ModuleInitializationLevel level) {
    if (level == MODULE_INITIALIZATION_LEVEL_SCENE) ClassDB::register_class<AcademySpeech>();
}

extern "C" {
GDExtensionBool GDE_EXPORT academy_speech_init(GDExtensionInterfaceGetProcAddress get_proc,
        GDExtensionClassLibraryPtr library, GDExtensionInitialization *initialization) {
    GDExtensionBinding::InitObject engine(get_proc, library, initialization);
    engine.register_initializer(init_speech);
    engine.register_terminator([](ModuleInitializationLevel) {});
    engine.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return engine.init();
}
}
