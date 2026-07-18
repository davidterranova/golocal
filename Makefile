BINARY=golocal

# system variables
TARGET_DIR=target
BRANCH ?= $(shell git branch | grep "^\*" | sed 's/^..//')
COMMIT ?= $(shell git rev-parse --short HEAD)
VERSION=0.1-$(COMMIT)
BUILDTIME ?= $(shell date -u +%FT%T)

LINT ?= golangci-lint

# build flags
GOOS ?= darwin
GOARCH ?= arm64
BUILD_ENV=CGO_ENABLED=0
LDFLAGS=-ldflags='-w -s -X github.com/davidterranova/golocal/cmd.Version=${VERSION} -X github.com/davidterranova/golocal/cmd.BuildTime=${BUILDTIME}'
BUILD_FLAGS=-a
GOBUILD=go build

# Docker multi-platform build configuration
DOCKER_REPO=terranovadavid/golocal
PLATFORMS=linux/amd64,linux/arm64

# build
.PHONY: build-docker
build-docker:
	docker buildx create --use --name multiarch-builder --driver docker-container --bootstrap || true
	docker buildx build \
		--platform $(PLATFORMS) \
		--tag golocal:$(VERSION) \
		--tag golocal:latest \
		--tag $(DOCKER_REPO):$(VERSION) \
		--tag $(DOCKER_REPO):latest \
		--push \
		.

.PHONY: build-docker-single
build-docker-single:
	docker build -t golocal:$(VERSION) .
	docker tag golocal:$(VERSION) golocal:latest
	docker tag golocal:latest $(DOCKER_REPO):$(VERSION)
	docker tag golocal:latest $(DOCKER_REPO):latest
	docker push $(DOCKER_REPO):latest

.PHONY: build-docker-multiarch-local
build-docker-multiarch-local:
	docker buildx create --use --name multiarch-builder --driver docker-container --bootstrap || true
	docker buildx build \
		--platform $(PLATFORMS) \
		--tag $(DOCKER_REPO):$(VERSION) \
		--tag $(DOCKER_REPO):latest \
		--load \
		.

.PHONY: docker-setup-buildx
docker-setup-buildx:
	docker buildx create --use --name multiarch-builder --driver docker-container --bootstrap
	docker buildx inspect --builder multiarch-builder

.PHONY: docker-cleanup-buildx
docker-cleanup-buildx:
	docker buildx rm multiarch-builder || true

.PHONY: build
build: clean prepare
	$(BUILD_ENV) $(GOBUILD) $(BUILD_FLAGS) $(LDFLAGS) -o $(TARGET_DIR)/$(BINARY)

.PHONY: clean
clean:
	rm -rf $(TARGET_DIR)

.PHONY: prepare
prepare:
	mkdir -p $(TARGET_DIR)


# development
.PHONY: lint
lint:
	$(LINT) run ./...

.PHONY: lint-fix
lint-fix:
	$(LINT) run --fix ./...

.PHONY: test-unit
test-unit:
	find . -name '.sequence' -type d | xargs rm -rf
	go test ./... -v -count=1 -race -cover

# it requires having a mockgen installed. See: https://github.com/golang/mock
.PHONY: mockgen
mockgen:
	go generate ./...