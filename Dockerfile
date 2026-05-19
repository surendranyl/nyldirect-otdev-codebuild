# -------- Build stage (Maven + Java 8) --------
FROM maven:3.8.8-eclipse-temurin-8 AS build
WORKDIR /build

# Copy everything (needed because the Ping jar is inside src/main/webapp/WEB-INF/lib)
COPY . .

# Install vendor jar into the container's local Maven repo (inside Docker)
RUN mvn -q install:install-file \
  -Dfile=opentoken-adapter-2.6.2.jar \
  -DgroupId=com.pingidentity \
  -DartifactId=opentoken-adapter \
  -Dversion=2.6.2 \
  -Dpackaging=jar \
  -DgeneratePom=true

# Build WAR (finalName=auth -> target/auth.war)
RUN mvn -DskipTests clean package

# -------- Runtime stage (Tomcat 9 + Java 8) --------
# Tomcat 9 is required for javax.* apps (Spring Boot 2.7 + servlet 3.1)
FROM tomcat:10.1-jdk11-temurin

# Create your custom folder like local
RUN mkdir -p /usr/local/tomcat/webapps-javaee

# Copy WAR into webapps-javaee
# Your existing steps
RUN rm -rf /usr/local/tomcat/webapps/*
#COPY auth.war /usr/local/tomcat/webapps-javaee/auth.war
#COPY gbsauth.war /usr/local/tomcat/webapps-javaee/gbsauth.war
COPY nyldirectauth.war /usr/local/tomcat/webapps-javaee/nyldirectauth.war

# Ensure permissions
RUN chmod 644 $JAVA_HOME/lib/security/cacerts


#Copy cacert files to Java folder
# Replace JVM truststore with corporate-approved one
COPY cacerts $JAVA_HOME/lib/security/cacerts

ENV JAVA_OPTS="-Xms256m -Xmx1024m -Dspring.profiles.active=model"

EXPOSE 8080
CMD ["catalina.sh", "run"]
