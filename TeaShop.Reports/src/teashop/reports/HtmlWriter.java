package teashop.reports;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Types;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/** Перетворює результат запиту на самодостатню HTML-сторінку з кнопкою друку. */
final class HtmlWriter {

    private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("dd.MM.yyyy");
    private static final DateTimeFormatter STAMP = DateTimeFormatter.ofPattern("dd.MM.yyyy HH:mm");

    private static final String CSS = """
        body{font-family:"Segoe UI",Arial,sans-serif;margin:24px;color:#222}
        h1{font-size:22px;margin:0 0 6px}
        .desc{color:#444;margin:0 0 4px;max-width:900px}
        .meta{color:#777;font-size:13px;margin-bottom:16px}
        table{border-collapse:collapse;width:100%;font-size:14px}
        th,td{border:1px solid #b5b5b5;padding:6px 10px;text-align:left;vertical-align:top}
        th{background:#e4eddf}
        td.num,th.num{text-align:right;white-space:nowrap}
        td.idx,th.idx{width:40px;text-align:right;color:#666}
        tbody tr:nth-child(even) td{background:#f8f8f8}
        .empty{color:#777;text-align:center}
        .foot{margin-top:12px;font-size:13px;color:#555}
        button{font-size:14px;padding:6px 16px;margin-bottom:16px;cursor:pointer}
        @media print{.noprint{display:none}body{margin:0}th{background:#eee !important}}
        """;

    private HtmlWriter() { }

    /** Записує звіт у файл і повертає кількість рядків даних. */
    static int write(Path file, Reports.Def def, ResultSet rs, LocalDate from, LocalDate to)
            throws IOException, SQLException {

        ResultSetMetaData md = rs.getMetaData();
        int cols = md.getColumnCount();
        boolean[] numeric = new boolean[cols + 1];
        for (int c = 1; c <= cols; c++) numeric[c] = isNumeric(md.getColumnType(c));

        StringBuilder sb = new StringBuilder(8192);
        sb.append("<!DOCTYPE html>\n<html lang=\"uk\">\n<head>\n<meta charset=\"utf-8\">\n")
          .append("<title>").append(esc("Звіт №" + def.number() + ": " + def.title())).append("</title>\n")
          .append("<style>\n").append(CSS).append("</style>\n</head>\n<body>\n")
          .append("<button class=\"noprint\" onclick=\"window.print()\">Друкувати</button>\n")
          .append("<h1>").append(esc("Звіт №" + def.number() + ". " + def.title())).append("</h1>\n")
          .append("<p class=\"desc\">").append(esc(def.description())).append("</p>\n")
          .append("<div class=\"meta\">");
        if (def.needsPeriod()) {
            sb.append("Період: ").append(from.format(DATE)).append(" – ").append(to.format(DATE)).append(" &nbsp;|&nbsp; ");
        }
        sb.append("Сформовано: ").append(LocalDateTime.now().format(STAMP)).append("</div>\n");

        sb.append("<table>\n<thead><tr><th class=\"idx\">№</th>");
        for (int c = 1; c <= cols; c++) {
            sb.append("<th").append(numeric[c] ? " class=\"num\"" : "").append(">")
              .append(esc(md.getColumnLabel(c))).append("</th>");
        }
        sb.append("</tr></thead>\n<tbody>\n");

        int rows = 0;
        while (rs.next()) {
            rows++;
            sb.append("<tr><td class=\"idx\">").append(rows).append("</td>");
            for (int c = 1; c <= cols; c++) {
                String v = rs.getString(c);
                if (v != null && isDecimal(md.getColumnType(c))) v = v.replace('.', ',');
                sb.append("<td").append(numeric[c] ? " class=\"num\"" : "").append(">")
                  .append(v == null ? "" : esc(v)).append("</td>");
            }
            sb.append("</tr>\n");
        }
        if (rows == 0) {
            sb.append("<tr><td class=\"empty\" colspan=\"").append(cols + 1).append("\">Немає даних</td></tr>\n");
        }
        sb.append("</tbody>\n</table>\n<div class=\"foot\">Рядків: ").append(rows).append("</div>\n</body>\n</html>\n");

        Files.createDirectories(file.toAbsolutePath().getParent());
        Files.writeString(file, sb.toString(), StandardCharsets.UTF_8);
        return rows;
    }

    private static boolean isNumeric(int type) {
        return switch (type) {
            case Types.TINYINT, Types.SMALLINT, Types.INTEGER, Types.BIGINT,
                 Types.DECIMAL, Types.NUMERIC, Types.FLOAT, Types.REAL, Types.DOUBLE -> true;
            default -> false;
        };
    }
    private static boolean isDecimal(int t) {
    return t == Types.DECIMAL || t == Types.NUMERIC || t == Types.FLOAT
        || t == Types.REAL || t == Types.DOUBLE;
}

    private static String esc(String s) {
        StringBuilder out = new StringBuilder(s.length() + 16);
        for (int i = 0; i < s.length(); i++) {
            char ch = s.charAt(i);
            switch (ch) {
                case '&' -> out.append("&amp;");
                case '<' -> out.append("&lt;");
                case '>' -> out.append("&gt;");
                case '"' -> out.append("&quot;");
                default -> out.append(ch);
            }
        }
        return out.toString();
    }
}
