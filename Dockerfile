# Portfolio demo. Build only the application and use disposable data.
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build
COPY pom.xml .
COPY src ./src
# The hosted demo uses a fresh embedded database, never the development MySQL account.
RUN sed -i '/<dependencies>/a\    <dependency><groupId>com.h2database</groupId><artifactId>h2</artifactId><scope>runtime</scope></dependency>' pom.xml
RUN cd src/main/resources && cp static/supplier.html static/index.html && printf '%s\n' \
  'spring.datasource.url=jdbc:h2:mem:inventory;MODE=MySQL;NON_KEYWORDS=USER,VALUE,TRANSACTION;DB_CLOSE_DELAY=-1' \
  'spring.datasource.username=sa' 'spring.datasource.password=' \
  'spring.jpa.hibernate.ddl-auto=create-drop' 'spring.h2.console.enabled=false' \
  'spring.jpa.open-in-view=false' 'spring.sql.init.mode=never' > application.properties
RUN mvn -B -ntp package -DskipTests

FROM eclipse-temurin:21-jre
WORKDIR /app
RUN mkdir -p data && chown -R 10001:0 /app
COPY --from=build /build/target/*.jar /app/demo.jar
USER 10001
ENV JAVA_TOOL_OPTIONS="-Xms48m -Xmx240m -XX:MaxMetaspaceSize=140m -XX:ActiveProcessorCount=2 -Djava.awt.headless=true" OPEN_BROWSER=false SERVER_FORWARD_HEADERS_STRATEGY=framework
EXPOSE 10000
CMD ["sh", "-c", "exec java -jar demo.jar --server.address=0.0.0.0 --server.port=${PORT:-10000}"]
