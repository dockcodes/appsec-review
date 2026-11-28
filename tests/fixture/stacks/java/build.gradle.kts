plugins {
    java
    war
}
dependencies {
    implementation("org.apache.logging.log4j:log4j-core:2.14.1")
    implementation("com.fasterxml.jackson.core:jackson-databind:2.17.2")
    runtimeOnly("org.apache.logging.log4j:log4j-core:2.24.1")
}
