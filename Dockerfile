FROM golang:alpine as builder

# Install dependencies
RUN apk update && apk add --no-cache git make

# Set up build arguments for multi-architecture support
ARG TARGETOS
ARG TARGETARCH

RUN mkdir /golocal
WORKDIR /golocal
COPY . .
RUN go get -d -v

# Build for the target platform using Docker's automatic platform detection
RUN make build GOOS=${TARGETOS:-linux} GOARCH=${TARGETARCH:-amd64}

FROM scratch
COPY --from=builder /golocal/target/golocal /go/bin/golocal
ENTRYPOINT [ "/go/bin/golocal" ]