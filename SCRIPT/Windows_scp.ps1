##
#Replace the following variables with your personal information
$PERSONAL_NETWORK
$PERSONAL_SSH_PORT
$DOCKER_DATA_DIRECTORY
$PERSONAL_SSH_KEY

ssh -t -p ${PERSONAL_SSH_PORT} -i "$env:USERPROFILE\.ssh\${PERSONAL_SSH_KEY_NAME}" docker@${PERSONAL_NETWORK}.2 'echo "${PERSONAL_SSH_KEY}" | sudo tee /root/.ssh/authorized_keys' ; scp -r -P ${PERSONAL_SSH_PORT} -i "$env:USERPROFILE\.ssh\${PERSONAL_SSH_KEY_NAME}" root@${PERSONAL_NETWORK}.2:/${DOCKER_DATA_DIRECTORY}/docker/ "E:\" ; ssh -t -p ${PERSONAL_SSH_PORT} -i "$env:USERPROFILE\.ssh\${PERSONAL_SSH_KEY_NAME}" docker@${PERSONAL_NETWORK}.2 'sudo rm root/.ssh/authorized_keys'