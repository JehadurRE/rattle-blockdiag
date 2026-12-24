FROM scratch
COPY rattle-blockdiag /rattle-blockdiag
ENTRYPOINT ["/rattle-blockdiag"]
