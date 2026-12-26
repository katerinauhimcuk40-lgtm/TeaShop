package teashop.reports;

import java.awt.Desktop;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.Reader;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.Date;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.List;
import java.util.Properties;
import java.util.Scanner;

/**
 * Генератор звітів TeaShop. Читає дані з БД TeaShop_Reports, формує HTML-файли
 * й відкриває їх у браузері (звідти звіт можна надрукувати).
 *
 * Запуск: java -jar TeaShopReports.jar [1|2|3|4|all] [--from yyyy-MM-dd] [--to yyyy-MM-dd] [--no-open]
 * Без параметрів показується меню. Повідомлення в консолі навмисно англійською:
 * консоль Windows не завжди показує українські літери.
 */
public final class Main {

    private Main() { }

    public static void main(String[] args) {
        try {
            run(args);
        } catch (SQLException e) {
            System.out.println("Database error: " + e.getMessage());
            hint(e.getMessage());
            System.exit(1);
        } catch (Exception e) {
            System.out.println("Error: " + e.getMessage());
            System.exit(1);
        }
    }

    private static void run(String[] args) throws Exception {
        Properties cfg = loadConfig();
        LocalDate from = parseDate(cfg.getProperty("period.from", "2026-11-01"));
        LocalDate to = parseDate(cfg.getProperty("period.to", "2026-11-30"));
        Path outDir = Path.of(cfg.getProperty("output", "output"));
        boolean open = true;
        List<String> selection = new ArrayList<>();

        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "--from" -> from = parseDate(next(args, ++i));
                case "--to" -> to = parseDate(next(args, ++i));
                case "--no-open" -> open = false;
                default -> selection.add(args[i]);
            }
        }

        try (Connection con = connect(cfg)) {
            if (!selection.isEmpty()) {
                for (Reports.Def d : pick(selection)) {
                    generate(con, d, outDir, from, to, open);
                }
                return;
            }
            menu(con, outDir, from, to, open);
        }
    }

    // ---------- меню ----------

    private static void menu(Connection con, Path outDir, LocalDate from, LocalDate to, boolean open) throws Exception {
        Scanner in = new Scanner(System.in);
        while (true) {
            System.out.println();
            System.out.println("TeaShop reports");
            System.out.println("  1 - Clients and purchased teas");
            System.out.println("  2 - Most popular teas");
            System.out.println("  3 - Tastings and participants");
            System.out.println("  4 - Purchase totals per client for a period");
            System.out.println("  A - All reports");
            System.out.println("  0 - Exit");
            System.out.print("Choose: ");
            if (!in.hasNextLine()) return;
            String s = in.nextLine().trim();
            if (s.equals("0")) return;

            List<Reports.Def> chosen;
            try {
                chosen = pick(List.of(s));
            } catch (IllegalArgumentException e) {
                System.out.println(e.getMessage());
                continue;
            }

            LocalDate f = from;
            LocalDate t = to;
            if (chosen.stream().anyMatch(Reports.Def::needsPeriod)) {
                f = ask(in, "Period start", from);
                t = ask(in, "Period end", to);
            }
            for (Reports.Def d : chosen) {
                generate(con, d, outDir, f, t, open);
            }
        }
    }

    private static LocalDate ask(Scanner in, String label, LocalDate def) {
        while (true) {
            System.out.print(label + " (yyyy-MM-dd, Enter = " + def + "): ");
            if (!in.hasNextLine()) return def;
            String s = in.nextLine().trim();
            if (s.isEmpty()) return def;
            try {
                return LocalDate.parse(s);
            } catch (DateTimeParseException e) {
                System.out.println("Wrong date format. Example: 2026-11-30");
            }
        }
    }

    // ---------- генерація ----------

    private static void generate(Connection con, Reports.Def d, Path outDir,
                                 LocalDate from, LocalDate to, boolean open) throws Exception {
        if (d.needsPeriod() && from.isAfter(to)) {
            throw new IllegalArgumentException("Period start is after period end.");
        }
        Path file = outDir.resolve("report" + d.number() + ".html");
        int rows;
        try (PreparedStatement ps = con.prepareStatement(d.sql())) {
            if (d.needsPeriod()) {
                ps.setDate(1, Date.valueOf(from));
                ps.setDate(2, Date.valueOf(to));
            }
            try (ResultSet rs = ps.executeQuery()) {
                rows = HtmlWriter.write(file, d, rs, from, to);
            }
        }
        System.out.println("Report " + d.number() + ": " + rows + " rows -> " + file.toAbsolutePath());
        if (open) openInBrowser(file);
    }

    private static List<Reports.Def> pick(List<String> selection) {
        List<Reports.Def> result = new ArrayList<>();
        for (String s : selection) {
            String v = s.trim().toLowerCase();
            if (v.equals("all") || v.equals("a")) {
                return Reports.ALL;
            }
            try {
                int n = Integer.parseInt(v);
                Reports.Def found = Reports.ALL.stream().filter(d -> d.number() == n).findFirst().orElse(null);
                if (found == null) throw new IllegalArgumentException("No such report: " + s + " (use 1-4 or all).");
                result.add(found);
            } catch (NumberFormatException e) {
                throw new IllegalArgumentException("Unknown option: " + s + " (use 1-4, all, --from, --to, --no-open).");
            }
        }
        return result;
    }

    private static void openInBrowser(Path file) {
        try {
            if (Desktop.isDesktopSupported() && Desktop.getDesktop().isSupported(Desktop.Action.BROWSE)) {
                Desktop.getDesktop().browse(file.toUri());
                return;
            }
        } catch (Exception ignored) {
            // переходимо до запасного способу
        }
        try {
            new ProcessBuilder("rundll32", "url.dll,FileProtocolHandler", file.toUri().toString()).start();
        } catch (IOException e) {
            System.out.println("Open the file manually: " + file.toAbsolutePath());
        }
    }

    // ---------- конфігурація та підключення ----------

    private static Properties loadConfig() throws IOException {
        Path p = Path.of("config.properties");
        if (!Files.exists(p)) {
            throw new IOException("config.properties not found in " + Path.of("").toAbsolutePath()
                    + ". Run the program from its own folder (use the .bat files).");
        }
        Properties props = new Properties();
        try (Reader r = new InputStreamReader(Files.newInputStream(p), StandardCharsets.UTF_8)) {
            props.load(r);
        }
        return props;
    }

    private static Connection connect(Properties cfg) throws SQLException {
        String url = cfg.getProperty("url", "").trim();
        if (url.isEmpty()) throw new SQLException("'url' is empty in config.properties");
        String user = cfg.getProperty("user", "").trim();
        String pass = cfg.getProperty("password", "");
        return user.isEmpty() ? DriverManager.getConnection(url) : DriverManager.getConnection(url, user, pass);
    }

    private static LocalDate parseDate(String s) {
        try {
            return LocalDate.parse(s.trim());
        } catch (DateTimeParseException e) {
            throw new IllegalArgumentException("Wrong date '" + s + "'. Use yyyy-MM-dd, e.g. 2026-11-30.");
        }
    }

    private static String next(String[] args, int i) {
        if (i >= args.length) throw new IllegalArgumentException("Missing value after " + args[i - 1]);
        return args[i];
    }

    private static void hint(String message) {
        if (message == null) return;
        String m = message.toLowerCase();
        if (m.contains("integrated authentication")) {
            System.out.println("Hint: copy mssql-jdbc_auth-*.x64.dll from the driver zip (auth\\x64) into the lib folder,");
            System.out.println("      or set user/password in config.properties and remove integratedSecurity=true from url.");
        } else if (m.contains("tcp/ip") || m.contains("connection refused") || m.contains("connect timed out")) {
            System.out.println("Hint: enable TCP/IP for SQL Server (SQL Server Configuration Manager) and restart the service,");
            System.out.println("      then check the host/port in config.properties.");
        } else if (m.contains("login failed") || m.contains("cannot open database")) {
            System.out.println("Hint: check that database TeaShop_Reports exists (run 02 and 04 scripts) and the login has access.");
        }
    }
}
