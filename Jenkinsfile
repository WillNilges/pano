pipeline {
    environment {
        GIT_REPO = "https://github.com/willnilges/pano"
        BRANCH = "main"
        IMAGE_TAG = "latest"
        IMAGE_REPO_NAME = "willnilges/pano"
    }
    agent any
    stages {
        stage("Clone Github Repo") {
            steps {
                git branch: "${BRANCH}", url: "${GIT_REPO}"
            }
        }
        stage("Build Docker image") {
            steps {
                script {
                    sh "docker build -t ${IMAGE_REPO_NAME} ."
                }
            }
        }
    }

}
