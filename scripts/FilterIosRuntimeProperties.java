import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Properties;
import java.util.Set;

public class FilterIosRuntimeProperties {
    public static void main(String[] args) throws Exception {
        var path = Path.of(args[0]);
        var properties = new Properties();
        try (var input = Files.newInputStream(path)) {
            properties.load(input);
        }

        var allowed = Set.of(
            "NUVIO_IOS_DISTRIBUTION", "NUVIO_ANDROID_DISTRIBUTION",
            "NUVIO_SUPABASE_URL", "NUVIO_SUPABASE_ANON_KEY", "NUVIO_SUPABASE_FALLBACK_URL",
            "SENTRY_DSN", "TMDB_API_KEY", "TRAKT_CLIENT_ID", "TRAKT_CLIENT_SECRET",
            "TRAKT_REDIRECT_URI", "SIMKL_CLIENT_ID", "SIMKL_REDIRECT_URI", "SIMKL_APP_NAME",
            "MDBLIST_CLIENT_ID", "INTRODB_API_URL", "IMDB_RATINGS_API_BASE_URL",
            "IMDB_TAPFRAME_API_BASE_URL", "OMDB_API_KEY", "PREMIUMIZE_CLIENT_ID",
            "CONTRIBUTIONS_URL", "SUPPORTERS_WALL_URL", "DONATIONS_BASE_URL", "DONATIONS_DONATE_URL"
        );
        properties.stringPropertyNames().stream()
            .filter(key -> !allowed.contains(key))
            .forEach(properties::remove);

        var output = new ByteArrayOutputStream();
        properties.store(output, null);
        var lines = output.toString(StandardCharsets.ISO_8859_1).lines().skip(1).sorted().toList();
        Files.write(path, lines, StandardCharsets.ISO_8859_1);
    }
}
