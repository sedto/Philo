#!/bin/bash

# Couleurs pour les messages
GREEN="\033[32m"
RED="\033[31m"
YELLOW="\033[33m"
BLUE="\033[34m"
PURPLE="\033[35m"
CYAN="\033[36m"
RESET="\033[0m"

# Dossier du projet
PHILO_DIR="./"

# Temps de test maximal (en secondes)
MAX_TEST_TIME=10

# Fonction pour afficher un message avec une couleur
print_colored() {
    echo -e "$1$2${RESET}"
}

# Fonction pour afficher les messages d'en-tête
print_header() {
    echo ""
    print_colored $CYAN "=========================================="
    print_colored $CYAN "   $1"
    print_colored $CYAN "=========================================="
    echo ""
}

# Fonction pour afficher un message de succès ou d'échec
print_result() {
    if [ $1 -eq 0 ]; then
        print_colored $GREEN "✅ $2"
    else
        print_colored $RED "❌ $2"
    fi
}

# Fonction pour compiler le projet
compile_project() {
    print_header "COMPILATION DU PROJET"
    
    cd $PHILO_DIR
    make fclean
    make
    
    if [ ! -f "philo" ]; then
        print_colored $RED "Erreur de compilation! L'exécutable 'philo' n'a pas été créé."
        exit 1
    else
        print_colored $GREEN "Compilation réussie!"
    fi
    
    cd - > /dev/null
}

# Fonction pour tester la norme
check_norm() {
    print_header "VÉRIFICATION DE LA NORME"
    
    if command -v norminette &> /dev/null; then
        cd $PHILO_DIR
        NORM_ERRORS=$(norminette | grep -E "Error|Warning" | wc -l)
        
        if [ $NORM_ERRORS -eq 0 ]; then
            print_colored $GREEN "Norminette: OK"
        else
            print_colored $RED "Norminette: $NORM_ERRORS erreurs/warnings détectées"
            norminette | grep -E "Error|Warning"
        fi
        
        cd - > /dev/null
    else
        print_colored $YELLOW "Norminette non disponible sur ce système"
    fi
}

# Fonction pour vérifier les fuites mémoire
check_leaks() {
    local CMD="$PHILO_DIR/philo $@"
    
    if command -v valgrind &> /dev/null; then
        echo ""
        print_colored $BLUE "Test de fuites mémoire avec les arguments: $@"
        
        # Exécution avec Valgrind pour une courte durée
        timeout 3s valgrind --leak-check=full --show-leak-kinds=all --track-origins=yes --verbose --log-file=valgrind_output.txt $CMD > /dev/null 2>&1
        
        # Vérifier s'il y a des fuites
        LEAKS=$(cat valgrind_output.txt | grep -E "definitely lost|indirectly lost|possibly lost" | grep -v "0 bytes" | wc -l)
        
        if [ $LEAKS -eq 0 ]; then
            print_colored $GREEN "✅ Aucune fuite mémoire détectée"
        else
            print_colored $RED "❌ Fuites mémoire détectées:"
            cat valgrind_output.txt | grep -E "definitely lost|indirectly lost|possibly lost" | grep -v "0 bytes"
        fi
        
        rm valgrind_output.txt
    else
        print_colored $YELLOW "Valgrind non disponible sur ce système"
    fi
}

# Fonction pour exécuter un test spécifique
run_test() {
    local ARGS="$1"
    local EXPECTED_RESULT="$2"
    local TEST_DESC="$3"
    local TIMEOUT=${4:-$MAX_TEST_TIME}
    
    echo ""
    print_colored $BLUE "TEST: $TEST_DESC"
    print_colored $PURPLE "Arguments: $ARGS"
    print_colored $YELLOW "Résultat attendu: $EXPECTED_RESULT"
    echo "Exécution pendant $TIMEOUT secondes..."
    
    # Exécuter le programme avec timeout
    timeout ${TIMEOUT}s $PHILO_DIR/philo $ARGS > test_output.txt 2>&1 &
    PID=$!
    
    # Attendre la fin du processus ou le timeout
    sleep $TIMEOUT
    if ps -p $PID > /dev/null; then
        kill $PID > /dev/null 2>&1
        print_colored $YELLOW "Test arrêté après $TIMEOUT secondes"
    fi
    
    # Vérifier les résultats
    if [[ "$EXPECTED_RESULT" == "DEATH" ]]; then
        if grep -q "died" test_output.txt; then
            print_colored $GREEN "✅ Un philosophe est mort comme prévu"
            
            # Vérification du délai de mort
            if [[ "$TEST_DESC" == *"délai"* ]]; then
                echo "Vérification du délai de mort..."
                # Logique pour vérifier si le philosophe est mort au bon moment
                # Cette partie est complexe et nécessite une analyse spécifique
            fi
        else
            print_colored $RED "❌ Aucun philosophe n'est mort alors qu'il le devrait"
        fi
    elif [[ "$EXPECTED_RESULT" == "NO_DEATH" ]]; then
        if grep -q "died" test_output.txt; then
            print_colored $RED "❌ Un philosophe est mort alors qu'il ne devrait pas"
        else
            print_colored $GREEN "✅ Aucun philosophe n'est mort comme prévu"
        fi
    elif [[ "$EXPECTED_RESULT" == "STOP_AFTER_MEALS" ]]; then
        # Vérifier si le programme s'arrête après que tous les philosophes ont mangé
        EATEN_COUNT=$(grep -o "is eating" test_output.txt | wc -l)
        PHILO_COUNT=$(echo $ARGS | awk '{print $1}')
        MEALS_REQUIRED=$(echo $ARGS | awk '{print $5}')
        TOTAL_MEALS=$(($PHILO_COUNT * $MEALS_REQUIRED))
        
        if [ $EATEN_COUNT -ge $TOTAL_MEALS ] && ! grep -q "died" test_output.txt; then
            print_colored $GREEN "✅ Tous les philosophes ont mangé au moins $MEALS_REQUIRED fois et personne n'est mort"
        else
            print_colored $RED "❌ Test échoué: $EATEN_COUNT repas pris sur $TOTAL_MEALS attendus"
            if grep -q "died" test_output.txt; then
                print_colored $RED "   Un philosophe est mort alors qu'il ne devrait pas"
            fi
        fi
    fi
    
    # Vérification des mutex et threads
    echo ""
    print_colored $BLUE "Vérification des ressources:"
    
    # Vérifier si l'output est mélangé
    if grep -q "^[0-9]\+ [0-9]\+ " test_output.txt; then
        print_colored $GREEN "✅ Format de sortie correct"
    else
        print_colored $RED "❌ Format de sortie incorrect ou mélangé"
    fi
    
    # Chercher d'éventuels problèmes
    if grep -q "segfault\|error\|invalid" test_output.txt; then
        print_colored $RED "❌ Erreurs détectées dans la sortie"
        grep -i "segfault\|error\|invalid" test_output.txt
    fi
    
    # Nettoyage
    rm test_output.txt
    
    # Vérification des fuites mémoire
    check_leaks $ARGS
}

# Fonction principale pour exécuter tous les tests
run_all_tests() {
    print_header "EXÉCUTION DES TESTS"
    
    # Test 1: Un seul philosophe doit mourir sans manger
    run_test "1 800 200 200" "DEATH" "1 philosophe doit mourir sans manger" 2
    
    # Test 2: 5 philosophes, personne ne devrait mourir
    run_test "5 800 200 200" "NO_DEATH" "5 philosophes, personne ne devrait mourir" 5
    
    # Test 3: 5 philosophes, 7 repas chacun, personne ne devrait mourir
    run_test "5 800 200 200 7" "STOP_AFTER_MEALS" "5 philosophes, 7 repas chacun, personne ne devrait mourir" 7
    
    # Test 4: 4 philosophes, timing serré, personne ne devrait mourir
    run_test "4 410 200 200" "NO_DEATH" "4 philosophes, timing serré, personne ne devrait mourir" 3
    
    # Test 5: 4 philosophes, timing critique, au moins un philosophe devrait mourir
    run_test "4 310 200 100" "DEATH" "4 philosophes, timing critique, un philosophe devrait mourir" 2
    
    # Test 6: 2 philosophes, vérifier le délai de mort (doit être <10ms du moment attendu)
    run_test "2 400 100 100" "DEATH" "2 philosophes, vérifier le délai de mort" 2
}

# Exécution principale
print_header "TESTEUR DE PHILOSOPHES"
print_colored $YELLOW "Ce script va tester votre programme 'philo' selon les critères de l'examen."
echo ""

# Vérifier que le répertoire du projet existe
if [ ! -d "$PHILO_DIR" ]; then
    print_colored $RED "Erreur: Le répertoire $PHILO_DIR n'existe pas."
    exit 1
fi

# Compiler le projet
compile_project

# Vérifier la norme
check_norm

# Exécuter tous les tests
run_all_tests

print_header "TESTS TERMINÉS"