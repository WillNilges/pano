pipeline {
    environment {
        GIT_REPO = "https://github.com/willnilges/pano"
        BRANCH = "main"
        IMAGE_TAG = "latest"
        IMAGE_REPO_NAME = "willnilges/pano"
        DOCKER_HUB_NYCMESHNET_MAPV2_PAT = credentials('docker-hub-nycmeshnet-pano-pat')
        SERVICE = "pano"
    }
    agent any
    stages {
        stage("Clone Git Repo") {
            steps {
                git branch: "${BRANCH}", url: "${GIT_REPO}"
            }
        }
        stage("Build Docker image") {
            steps {
                sh "docker build -t ${IMAGE_REPO_NAME}:${IMAGE_TAG} ."
            }
        }
        stage("Docker Login") {
            steps {
                script {
                    sh "echo ${DOCKER_HUB_NYCMESHNET_PANO_PAT} | docker login -u nycmeshnet --password-stdin"
                }
            }
        }
        stage("Push Docker image") {
            steps {
                script {
                    sh "docker push ${IMAGE_REPO_NAME}:${IMAGE_TAG}"
                    env.IMAGE_DIGEST = sh(returnStdout: true, script: "docker inspect --format='{{ index .RepoDigests 0 }}' ${IMAGE_REPO_NAME}:${IMAGE_TAG} | cut -d'@' -f2").trim()
                }
            }
        }
        stage("Deploy to dev3") {
            steps {
                withCredentials([
                    file(credentialsId: 'pano-deploy-secrets-yaml', variable: 'SECRETS_YAML'),
                    file(credentialsId: 'pano-kubeconfig', variable: 'KUBECONFIG')
                ]) {
                    withDockerContainer('nycmeshnet/map-v2-builder@sha256:ce6a219d0bafb1394fc402e8f50a2f6dd64c16f0226fdfac8314c58264c94e8f') {
                        sh """
                            helm version
                            cd infra/helm
                            helm --kubeconfig ${KUBECONFIG} --namespace ${NAMESPACE} upgrade --install ${SERVICE} -f ${SECRETS_YAML} --set image.digest=${IMAGE_DIGEST} ${SERVICE} 
                        """
                    }
                }
            }
        }
    }
}

