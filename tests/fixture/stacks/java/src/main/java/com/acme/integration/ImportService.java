package com.acme.integration;

public class ImportService {
    public Object readLegacy(InputStream in) throws Exception {
        ObjectInputStream ois = new ObjectInputStream(in);
        ObjectInputStream filtered = new ValidatingObjectInputStream(in);
        Yaml yaml = new Yaml();
        Yaml safeYaml = new Yaml(new SafeConstructor(new LoaderOptions()));
        mapper.activateDefaultTyping(LaissezFaireSubTypeValidator.instance, ObjectMapper.DefaultTyping.NON_FINAL);
        mapper.activateDefaultTyping(BasicPolymorphicTypeValidator.builder().allowIfSubType("com.acme.dto.").build());
        return ois.readObject();
    }

    public Document parse(InputStream xml) throws Exception {
        DocumentBuilderFactory dbf = DocumentBuilderFactory.newInstance();
        return dbf.newDocumentBuilder().parse(xml);
    }

    public Object evaluate(String expr, String rule) {
        Object v = new SpelExpressionParser().parseExpression(expr).getValue(ctx);
        Object c = new SpelExpressionParser().parseExpression("name.length()").getValue(ctx);
        Template t = new Template("user", new StringReader(rule), cfg);
        Template fixed = cfg.getTemplate("mail.ftl");
        Object ds = new InitialContext().lookup(rule);
        Object pool = new InitialContext().lookup("java:comp/env/jdbc/main");
        Class<?> plugin = Class.forName(rule);
        Class<?> driver = Class.forName(DRIVER_CLASS);
        Runtime.getRuntime().exec("convert " + rule + " out.png");
        new ProcessBuilder("git", "status").start();
        return v;
    }

    public void unzip(ZipInputStream zis, File dest) throws IOException {
        ZipEntry entry = zis.getNextEntry();
        File out = new File(dest, entry.getName());
        Path safe = dest.toPath().resolve(entry.getName()).normalize();
    }
}
