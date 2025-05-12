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

# Fonction pour vérifier les threads et mutex
check_thread_mutex() {
    print_header "VÉRIFICATION DES THREADS ET MUTEX"
    
    # Vérifier si le programme utilise des threads
    print_colored $BLUE "Vérification des threads:"
    
    # Lancer le programme en arrière-plan
    $PHILO_DIR/philo 5 800 200 200 > /dev/null 2>&1 &
    PID=$!
    
    # Attendre que le programme démarre
    sleep 1
    
    # Vérifier le nombre de threads
    if command -v pstree &> /dev/null; then
        THREAD_COUNT=$(pstree -p $PID | grep -o "philo" | wc -l)
        print_colored $YELLOW "Nombre de threads détectés: $THREAD_COUNT"
        
        if [ $THREAD_COUNT -gt 1 ]; then
            print_colored $GREEN "✅ Threads multiples détectés"
        else
            print_colored $RED "❌ Pas assez de threads détectés"
        fi
    else
        print_colored $YELLOW "pstree non disponible, utilisation de ps"
        THREAD_INFO=$(ps -T -p $PID | wc -l)
        THREAD_COUNT=$((THREAD_INFO - 1))  # Soustraire la ligne d'en-tête
        
        print_colored $YELLOW "Nombre de threads détectés: $THREAD_COUNT"
        
        if [ $THREAD_COUNT -gt 1 ]; then
            print_colored $GREEN "✅ Threads multiples détectés"
        else
            print_colored $RED "❌ Pas assez de threads détectés"
        fi
    fi
    
    # Vérifier l'utilisation des mutex
    print_colored $BLUE "Vérification des mutex:"
    
    if command -v gdb &> /dev/null; then
        # Créer un script GDB temporaire
        echo "set pagination off" > gdb_script.txt
        echo "attach $PID" >> gdb_script.txt
        echo "info threads" >> gdb_script.txt
        echo "thread apply all bt" >> gdb_script.txt
        echo "detach" >> gdb_script.txt
        echo "quit" >> gdb_script.txt
        
        # Exécuter GDB
        GDB_OUTPUT=$(gdb -x gdb_script.txt 2>&1)
        
        # Chercher les appels aux fonctions mutex
        MUTEX_CALLS=$(echo "$GDB_OUTPUT" | grep -c "pthread_mutex")
        
        print_colored $YELLOW "Nombre d'appels aux fonctions mutex détectés: $MUTEX_CALLS"
        
        if [ $MUTEX_CALLS -gt 0 ]; then
            print_colored $GREEN "✅ Utilisation de mutex détectée"
        else
            print_colored $RED "❌ Aucune utilisation de mutex détectée"
        fi
        
        # Nettoyage
        rm gdb_script.txt
    else
        print_colored $YELLOW "GDB non disponible, impossible de vérifier précisément l'utilisation des mutex"
        
        # Alternative: utiliser ltrace
        if command -v ltrace &> /dev/null; then
            print_colored $YELLOW "Utilisation de ltrace pour vérifier les appels mutex:"
            
            # Lancer un nouveau processus avec ltrace
            pkill -9 -P $PID &> /dev/null
            kill -9 $PID &> /dev/null
            
            ltrace -c $PHILO_DIR/philo 2 800 200 200 &> ltrace_output.txt &
            LTRACE_PID=$!
            
            sleep 2
            
            # Tuer le processus ltrace
            pkill -9 -P $LTRACE_PID &> /dev/null
            kill -9 $LTRACE_PID &> /dev/null
            
            # Vérifier les appels mutex
            MUTEX_CALLS=$(cat ltrace_output.txt | grep -c "pthread_mutex")
            
            print_colored $YELLOW "Nombre d'appels aux fonctions mutex détectés: $MUTEX_CALLS"
            
            if [ $MUTEX_CALLS -gt 0 ]; then
                print_colored $GREEN "✅ Utilisation de mutex détectée"
            else
                print_colored $RED "❌ Aucune utilisation de mutex détectée"
            fi
            
            # Nettoyage
            rm ltrace_output.txt
        else
            print_colored $YELLOW "Ni GDB ni ltrace ne sont disponibles. Vérification des mutex impossible."
        fi
    fi
    
    # Tuer le processus original s'il est toujours en cours
    pkill -9 -P $PID &> /dev/null
    kill -9 $PID &> /dev/null
}

# Fonction pour vérifier la précision des temps
check_timing_precision() {
    print_header "VÉRIFICATION DE LA PRÉCISION DES TEMPS"
    
    print_colored $BLUE "Test avec 2 philosophes et time_to_die=200ms:"
    
    # Exécuter le programme et capturer sa sortie
    $PHILO_DIR/philo 2 200 100 100 > timing_output.txt &
    PID=$!
    
    # Attendre jusqu'à ce qu'un philosophe meure ou jusqu'à timeout
    TIMEOUT=5
    COUNTER=0
    DIED=0
    
    while [ $COUNTER -lt $TIMEOUT ]; do
        if grep -q "died" timing_output.txt; then
            DIED=1
            break
        fi
        sleep 0.1
        COUNTER=$(echo "$COUNTER + 0.1" | bc)
    done
    
    # Analyser le moment de la mort
    if [ $DIED -eq 1 ]; then
        # Extraire le timestamp de mort
        DEATH_TIME=$(grep "died" timing_output.txt | head -1 | awk '{print $1}')
        
        print_colored $YELLOW "Temps de mort: ${DEATH_TIME}ms"
        
        # Calculer l'écart par rapport au temps attendu (200ms)
        # Note: cette analyse est simplifiée, le temps réel dépend du moment où le philosophe a commencé à manger
        EXPECTED_TIME=200
        
        # Vérifier si le temps est proche de la valeur attendue
        # Une analyse plus précise nécessiterait de suivre le dernier repas
        if [ $(echo "$DEATH_TIME > 190" | bc) -eq 1 ] && [ $(echo "$DEATH_TIME < 210" | bc) -eq 1 ]; then
            print_colored $GREEN "✅ Le temps de mort est proche de la valeur attendue (200ms)"
        else
            print_colored $RED "❌ Le temps de mort diffère significativement de la valeur attendue"
            print_colored $RED "   Temps attendu: ~200ms, Temps réel: ${DEATH_TIME}ms"
        fi
    else
        print_colored $RED "❌ Aucun philosophe n'est mort pendant le test de timing"
    fi
    
    # Tuer le processus s'il est toujours en cours
    pkill -9 -P $PID &> /dev/null
    kill -9 $PID &> /dev/null
    
    # Nettoyage
    rm timing_output.txt
}

# Fonction pour vérifier l'atomicité de l'affichage
check_output_atomicity() {
    print_header "VÉRIFICATION DE L'ATOMICITÉ DE L'AFFICHAGE"
    
    print_colored $BLUE "Vérification que l'affichage n'est jamais mélangé:"
    
    # Exécuter le programme avec beaucoup de philosophes pour stresser l'affichage
    $PHILO_DIR/philo 20 800 200 200 > atomicity_output.txt &
    PID=$!
    
    # Attendre quelques secondes pour générer suffisamment de sortie
    sleep 3
    
    # Tuer le processus
    pkill -9 -P $PID &> /dev/null
    kill -9 $PID &> /dev/null
    
    # Analyser la sortie
    # Un format valide devrait être: TIMESTAMP PHILO_ID ACTION
    INVALID_LINES=$(cat atomicity_output.txt | grep -v "^[0-9]\+ [0-9]\+ " | wc -l)
    
    if [ $INVALID_LINES -eq 0 ]; then
        print_colored $GREEN "✅ Toutes les lignes d'affichage sont correctement formatées"
    else
        print_colored $RED "❌ Il y a $INVALID_LINES lignes mal formatées dans la sortie"
        print_colored $RED "   Voici quelques exemples:"
        cat atomicity_output.txt | grep -v "^[0-9]\+ [0-9]\+ " | head -5
    fi
    
    # Vérifier s'il y a des lignes partielles ou entrelacées
    LINES_COUNT=$(cat atomicity_output.txt | wc -l)
    UNIQUE_ACTIONS=$(cat atomicity_output.txt | awk '{print $3 " " $4 " " $5}' | sort | uniq | wc -l)
    
    print_colored $YELLOW "Nombre total de lignes: $LINES_COUNT"
    print_colored $YELLOW "Nombre d'actions uniques: $UNIQUE_ACTIONS"
    
    if [ $UNIQUE_ACTIONS -lt 6 ]; then
        print_colored $GREEN "✅ L'affichage semble cohérent et non entrelacé"
    else
        print_colored $RED "❌ L'affichage pourrait être entrelacé (trop d'actions uniques)"
    fi
    
    # Nettoyage
    rm atomicity_output.txt
}

# Vérification avancée des temps de mort
check_death_timing() {
    print_header "VÉRIFICATION PRÉCISE DES TEMPS DE MORT"
    
    TIME_TO_DIE=300  # 300ms
    
    print_colored $BLUE "Test avec time_to_die=$TIME_TO_DIE ms:"
    
    # Exécuter avec des paramètres qui vont provoquer une mort
    $PHILO_DIR/philo 4 $TIME_TO_DIE 100 100 > death_timing.txt &
    PID=$!
    
    # Attendre jusqu'à ce qu'un philosophe meure ou jusqu'à timeout
    TIMEOUT=2
    COUNTER=0
    DIED=0
    
    while [ $COUNTER -lt $TIMEOUT ]; do
        if grep -q "died" death_timing.txt; then
            DIED=1
            break
        fi
        sleep 0.1
        COUNTER=$(echo "$COUNTER + 0.1" | bc)
    done
    
    # Analyser les timestamps
    if [ $DIED -eq 1 ]; then
        # Trouver le dernier repas avant la mort
        DEATH_LINE=$(grep "died" death_timing.txt | head -1)
        DEATH_TIME=$(echo $DEATH_LINE | awk '{print $1}')
        DEAD_PHILO=$(echo $DEATH_LINE | awk '{print $2}')
        
        print_colored $YELLOW "Philosophe $DEAD_PHILO est mort au temps ${DEATH_TIME}ms"
        
        # Trouver son dernier repas
        LAST_MEAL=$(grep "$DEAD_PHILO is eating" death_timing.txt | tail -1)
        
        if [ -n "$LAST_MEAL" ]; then
            LAST_MEAL_TIME=$(echo $LAST_MEAL | awk '{print $1}')
            print_colored $YELLOW "Son dernier repas était au temps ${LAST_MEAL_TIME}ms"
            
            # Calculer le temps écoulé entre le dernier repas et la mort
            TIME_ELAPSED=$(echo "$DEATH_TIME - $LAST_MEAL_TIME" | bc)
            
            print_colored $YELLOW "Temps écoulé: ${TIME_ELAPSED}ms (time_to_die: ${TIME_TO_DIE}ms)"
            
            # Vérifier la précision (devrait être moins de 10ms de différence)
            DIFF=$(echo "$TIME_ELAPSED - $TIME_TO_DIE" | bc)
            ABS_DIFF=$(echo "$DIFF < 0 ? -$DIFF : $DIFF" | bc)
            
            if [ $(echo "$ABS_DIFF <= 10" | bc) -eq 1 ]; then
                print_colored $GREEN "✅ Le temps de mort est précis (écart: ${ABS_DIFF}ms < 10ms)"
            else
                print_colored $RED "❌ Le temps de mort n'est pas assez précis (écart: ${ABS_DIFF}ms > 10ms)"
            fi
        else
            print_colored $RED "❌ Impossible de trouver le dernier repas du philosophe mort"
        fi
    else
        print_colored $RED "❌ Aucun philosophe n'est mort pendant le test"
    fi
    
    # Tuer le processus s'il est toujours en cours
    pkill -9 -P $PID &> /dev/null
    kill -9 $PID &> /dev/null
    
    # Nettoyage
    rm death_timing.txt
}

# Fonction principale
main() {
    print_header "TESTEUR AVANCÉ DE PHILOSOPHES"
    print_colored $YELLOW "Ce script effectue des vérifications avancées sur votre programme 'philo'."
    echo ""
    
    # Vérifier que le programme existe
    if [ ! -f "$PHILO_DIR/philo" ]; then
        print_colored $RED "Erreur: Le programme $PHILO_DIR/philo n'existe pas."
        exit 1
    fi
    
    # Exécuter les vérifications
    check_thread_mutex
    check_timing_precision
    check_output_atomicity
    check_death_timing
    
    print_header "TESTS AVANCÉS TERMINÉS"
}

# Exécuter le programme principal
main