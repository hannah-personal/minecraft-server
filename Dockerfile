FROM eclipse-temurin:25-jre
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl jq unzip \
 && rm -rf /var/lib/apt/lists/*
# Java 25 comes from the base image; add 21 and 17 for older Minecraft versions
COPY --from=eclipse-temurin:21-jre /opt/java/openjdk /opt/java/21
COPY --from=eclipse-temurin:17-jre /opt/java/openjdk /opt/java/17
RUN ln -s /opt/java/openjdk /opt/java/25
COPY start.sh /start.sh
COPY scripts/ /scripts/
RUN chmod +x /start.sh
RUN mkdir -p /data && chown 1000:1000 /data
USER 1000:1000
WORKDIR /data
EXPOSE 25565
CMD ["/start.sh"]