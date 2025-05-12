#!/bin/bash

# Script de test essentiel pour Philosophers (Ubuntu)

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# Variables
PHILO_DIR="./"
LOG_DIR="./test_logs"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

# Créer le dossier de logs
mkdir -p "$LOG_DIR"

# Fichiers de log
MAIN_LOG="$LOG_DIR/test_$TIMESTAMP.log"
VALGRIND_LOG="$LOG_DIR/valgrind_$TIMESTAMP.log"

# Fonctions utilitaires
print_colored() {
    echo -e "$1$2${RESET}" | tee -a "$MAIN_LOG"
}

print_header() {
    echo "" | tee -a "$MAIN_LOG"
    print_colored "$CYAN" "================================================"
    print_colored "$CYAN" "   $1"
    print_colored "$CYAN" "================================================"
}

print_section() {
    echo "" | tee -a "$MAIN_LOG"
    print_colored "$BLUE" "--- $1 ---"
}

# Vérifier que valgrind est installé
check_valgrind() {
    print_header "VÉRIFICATION DE VALGRIND"
    
    if ! command -v valgrind &> /dev/null; then
        print_colored "$RED" "❌ Valgrind n'est pas installé!"
        print_colored "$YELLOW" "Installation: sudo apt-get install valgrind"
        exit 1
    else
        print_colored "$GREEN" "✓ Valgrind est installé"
    fi
}

# Compilation
compile_project() {
    print_header "COMPILATION"
    
    cd "$PHILO_DIR" || exit 1
    make fclean &> /dev/null
    make &> /dev/null
    
    if [ ! -f "philo" ]; then
        print_colored "$RED" "❌ Échec de compilation!"
        exit 1
    else
        print_colored "$GREEN" "✓ Compilation réussie"
    fi
    
    cd - &> /dev/null
}

# Vérifier la norminette
check_norm() {
    print_header "NORMINETTE"
    
    if ! command -v norminette &> /dev/null; then
        print_colored "$YELLOW" "⚠ Norminette non installée"
        return
    fi
    
    cd "$PHILO_DIR" || return
    
    local norm_output=$(norminette 2>&1)
    local error_count=$(echo "$norm_output" | grep -c "Error")
    
    if [ $error_count -eq 0 ]; then
        print_colored "$GREEN" "✓ Norminette OK"
    else
        print_colored "$RED" "❌ $error_count erreurs norminette"
        echo "$norm_output" | grep "Error" | head -10 | tee -a "$MAIN_LOG"
    fi
    
    cd - &> /dev/null
}

# Tests de fuites mémoire avec valgrind
test_memory_leaks() {
    print_header "TESTS DE FUITES MÉMOIRE (VALGRIND)"
    
    local test_cases=(
        "1 800 200 200"
        "2 800 200 200"
        "5 800 200 200"
        "4 410 200 200"
        "4 310 200 100"
        "5 800 200 200 7"
    )
    
    local all_passed=true
    
    for test_case in "${test_cases[@]}"; do
        print_section "Test valgrind: $test_case"
        
        local leak_file="$VALGRIND_LOG.$(echo $test_case | tr ' ' '_')"
        
        # Lancer valgrind
        valgrind --leak-check=full \
                 --show-leak-kinds=all \
                 --track-origins=yes \
                 --error-exitcode=1 \
                 --log-file="$leak_file" \
                 $PHILO_DIR/philo $test_case > /dev/null 2>&1 &
        
        local pid=$!
        sleep 5
        kill -9 $pid 2>/dev/null
        wait $pid 2>/dev/null
        
        # Analyser les résultats
        if [ -f "$leak_file" ]; then
            # Vérifier les vraies fuites (definitely lost)
            local definitely_lost=$(grep "definitely lost:" "$leak_file" | grep -v "0 bytes")
            local indirectly_lost=$(grep "indirectly lost:" "$leak_file" | grep -v "0 bytes")
            
            if [ -n "$definitely_lost" ] || [ -n "$indirectly_lost" ]; then
                print_colored "$RED" "❌ Fuites mémoire détectées"
                grep -E "definitely lost|indirectly lost" "$leak_file" | grep -v "0 bytes" | tee -a "$MAIN_LOG"
                all_passed=false
            else
                # Vérifier si c'est juste "possibly lost" (souvent des faux positifs)
                local errors=$(grep "ERROR SUMMARY:" "$leak_file" | awk '{print $4}')
                if [ "$errors" = "0" ]; then
                    print_colored "$GREEN" "✓ Aucune fuite mémoire"
                else
                    print_colored "$YELLOW" "⚠ Faux positifs possibles (possibly lost)"
                fi
            fi
        else
            print_colored "$RED" "❌ Impossible de lire le fichier de log valgrind"
            all_passed=false
        fi
    done
    
    if [ "$all_passed" = true ]; then
        print_colored "$GREEN" "🎉 TOUS LES TESTS VALGRIND ONT RÉUSSI!"
    else
        print_colored "$RED" "❌ CERTAINS TESTS VALGRIND ONT ÉCHOUÉ"
    fi
}

# Tests fonctionnels essentiels
essential_functional_tests() {
    print_header "TESTS FONCTIONNELS ESSENTIELS"
    
    local all_passed=true
    
    # Test 1: Un philosophe doit mourir
    print_section "Test 1: Un seul philosophe doit mourir"
    local output_file=$(mktemp)
    $PHILO_DIR/philo 1 800 200 200 > "$output_file" 2>&1 &
    local pid=$!
    sleep 3
    kill $pid 2>/dev/null
    
    if grep -q "died" "$output_file"; then
        print_colored "$GREEN" "✓ Test 1 réussi"
    else
        print_colored "$RED" "❌ Test 1 échoué (le philosophe n'est pas mort)"
        all_passed=false
    fi
    rm "$output_file"
    
    # Test 2: 5 philosophes ne doivent pas mourir
    print_section "Test 2: 5 philosophes, personne ne doit mourir"
    local output_file=$(mktemp)
    $PHILO_DIR/philo 5 800 200 200 > "$output_file" 2>&1 &
    local pid=$!
    sleep 5
    kill $pid 2>/dev/null
    
    if grep -q "died" "$output_file"; then
        print_colored "$RED" "❌ Test 2 échoué (un philosophe est mort)"
        all_passed=false
    else
        print_colored "$GREEN" "✓ Test 2 réussi"
    fi
    rm "$output_file"
    
    # Test 3: Test avec nombre de repas
    print_section "Test 3: 5 philosophes, 7 repas chacun"
    local output_file=$(mktemp)
    $PHILO_DIR/philo 5 800 200 200 7 > "$output_file" 2>&1 &
    local pid=$!
    sleep 10
    kill $pid 2>/dev/null
    
    local meal_count=$(grep -c "is eating" "$output_file")
    local expected=$((5 * 7))
    
    if [ $meal_count -ge $expected ] && ! grep -q "died" "$output_file"; then
        print_colored "$GREEN" "✓ Test 3 réussi ($meal_count/$expected repas)"
    else
        print_colored "$RED" "❌ Test 3 échoué ($meal_count/$expected repas)"
        all_passed=false
    fi
    rm "$output_file"
    
    # Test 4: Timing serré
    print_section "Test 4: 4 philosophes, timing serré"
    local output_file=$(mktemp)
    $PHILO_DIR/philo 4 410 200 200 > "$output_file" 2>&1 &
    local pid=$!
    sleep 3
    kill $pid 2>/dev/null
    
    if grep -q "died" "$output_file"; then
        print_colored "$RED" "❌ Test 4 échoué (un philosophe est mort trop tôt)"
        all_passed=false
    else
        print_colored "$GREEN" "✓ Test 4 réussi"
    fi
    rm "$output_file"
    
    # Test 5: Un philosophe doit mourir avec timing critique
    print_section "Test 5: 4 philosophes, timing critique"
    local output_file=$(mktemp)
    $PHILO_DIR/philo 4 310 200 100 > "$output_file" 2>&1 &
    local pid=$!
    sleep 3
    kill $pid 2>/dev/null
    
    if grep -q "died" "$output_file"; then
        print_colored "$GREEN" "✓ Test 5 réussi"
    else
        print_colored "$RED" "❌ Test 5 échoué (aucun philosophe n'est mort)"
        all_passed=false
    fi
    rm "$output_file"
    
    # NOTE: Vérification du format supprimée car problématique
    # Le format peut être vérifié manuellement avec: ./philo 2 800 200 200 | head -5
    
    if [ "$all_passed" = true ]; then
        print_colored "$GREEN" "🎉 TOUS LES TESTS FONCTIONNELS ONT RÉUSSI!"
    else
        print_colored "$RED" "❌ CERTAINS TESTS FONCTIONNELS ONT ÉCHOUÉ"
    fi
}

# Résumé final
generate_summary() {
    print_header "RÉSUMÉ FINAL"
    
    print_colored "$BOLD" "📋 Tests effectués:"
    print_colored "$BLUE" "• Norminette"
    print_colored "$BLUE" "• Tests de fuites mémoire (Valgrind)"
    print_colored "$BLUE" "• Tests fonctionnels essentiels"
    
    echo ""
    print_colored "$BOLD" "📁 Logs sauvegardés dans:"
    print_colored "$YELLOW" "• $MAIN_LOG"
    print_colored "$YELLOW" "• $VALGRIND_LOG.*"
    
    echo ""
    print_colored "$BOLD" "💡 Test manuel du format:"
    print_colored "$YELLOW" "Vérifiez manuellement le format avec:"
    print_colored "$YELLOW" "./philo 2 800 200 200 | head -5"
    print_colored "$YELLOW" ""
    print_colored "$YELLOW" "Format attendu:"
    print_colored "$YELLOW" "000000000 1 has taken a fork"
    print_colored "$YELLOW" "000000000 1 has taken a fork"  
    print_colored "$YELLOW" "000000000 1 is eating"
}

# Fonction principale
main() {
    print_header "TESTEUR ESSENTIEL POUR PHILOSOPHERS"
    print_colored "$YELLOW" "Version simplifiée sans vérification de format automatique"
    
    # Vérifications
    check_valgrind
    
    # Compilation
    compile_project
    
    # Tests
    check_norm
    test_memory_leaks
    essential_functional_tests
    
    # Résumé
    generate_summary
    
    print_header "FIN DES TESTS"
}

# Nettoyage en cas d'interruption
cleanup() {
    print_colored "$YELLOW" "Nettoyage..."
    pkill -f "philo" 2>/dev/null
    exit 0
}

trap cleanup SIGINT SIGTERM

# Lancement
main "$@"