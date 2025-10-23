FC = gfortran
FLAGS = -O3 -fopenmp -march=native
SRC = types.f90 pricing.f90 io.f90 scenarios.f90 risk.f90 version.f90
MAIN_SRC = main_batch.f90
OBJ = $(SRC:.f90=.o)
MAIN_OBJ = $(MAIN_SRC:.f90=.o)
BIN = bankday_batch
TEST_SRC = test_bankday.f90
TEST_OBJ = $(TEST_SRC:.f90=.o)
TEST_BIN = test_bankday

# Installation prefix (can be overridden):
PREFIX ?= /usr/local
BIN_DIR = $(PREFIX)/bin
SHARE_DIR = $(PREFIX)/share/bankday
DOC_DIR = $(SHARE_DIR)/doc
DIST_DIR = dist
TARBALL = bankday-$(shell date +%Y%m%d)-$(shell git rev-parse --short HEAD 2>/dev/null || echo src).tar.gz

all: $(BIN)

$(BIN): $(OBJ) $(MAIN_OBJ)
	$(FC) $(FLAGS) -o $@ $(OBJ) $(MAIN_OBJ)

$(TEST_BIN): $(OBJ) $(TEST_OBJ)
	$(FC) $(FLAGS) -o $@ $(OBJ) $(TEST_OBJ)

%.o: %.f90
	$(FC) $(FLAGS) -c $<

clean:
	rm -f $(OBJ) $(MAIN_OBJ) $(BIN)
	rm -f $(TEST_OBJ) $(TEST_BIN)

run: $(BIN)
	./$(BIN) --positions ../data/positions.csv --scenarios ../data/scenarios.csv --out ../out --alpha95 0.95 --alpha99 0.99

test: $(TEST_BIN)
	./$(TEST_BIN)

install: $(BIN)
	mkdir -p $(BIN_DIR) $(DOC_DIR)
	install -m 0755 $(BIN) $(BIN_DIR)/$(BIN)
	install -m 0644 ../README.md $(DOC_DIR)/README.md
	@echo "Installed $(BIN) to $(BIN_DIR)"

uninstall:
	rm -f $(BIN_DIR)/$(BIN)
	rm -rf $(DOC_DIR)
	@echo "Uninstalled $(BIN) from $(BIN_DIR)"

dist: clean
	mkdir -p $(DIST_DIR)
	tar -czf $(DIST_DIR)/$(TARBALL) ../../bankday
	@echo "Created archive $(DIST_DIR)/$(TARBALL)"

.PHONY: all clean run
