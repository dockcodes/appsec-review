package com.acme.repo

class ReportRepository(private val jdbc: JdbcTemplate) {
    fun byOwner(owner: String): List<Report> =
        jdbc.query("SELECT * FROM reports WHERE owner = '$owner'", mapper)

    fun byOwnerSafe(owner: String): List<Report> =
        jdbc.query("SELECT * FROM reports WHERE owner = ?", mapper, owner)

    fun title(name: String) = "Report for $name"

    fun runTool(file: String): Process = ProcessBuilder(listOf("pdftotext", "-layout", "--", file)).start()
    fun version(): Process = ProcessBuilder(listOf("git", "rev-parse", "HEAD")).start()
}
